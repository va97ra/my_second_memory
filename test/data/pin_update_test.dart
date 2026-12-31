import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:ez_data/ez_data.dart';
import 'package:ezhednevnik_v2/src/features/security/state/security_provider.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/backup_test_support.dart';
import '../support/provider_test_support.dart';

const _record = 'app_pin_hash_v2';
const _salt = 'app_pin_salt_v2';

class _InterruptedStorage extends FlutterSecureStorage {
  const _InterruptedStorage({required this.after});
  final bool after;

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (key != _record || after) await super.write(key: key, value: value);
    if (key == _record) throw StateError('Interrupted secure write');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late AppCipher old;
  late String verifier;
  late String encrypted;
  const storage = FlutterSecureStorage();

  setUp(() async {
    root = await Directory.systemTemp.createTemp('diary_pin_');
    MediaStorage.debugRoot = root.path;
    SharedPreferences.setMockInitialValues({});
    final salt = AppCipher.randomSalt();
    old = await AppCipher.fromPin(pin: '1234', salt: salt);
    verifier = await old.encryptString('pin-ok');
    encrypted = await old.encryptString('Билеты #отпуск');
    FlutterSecureStorage.setMockInitialValues({
      _record: verifier,
      _salt: base64Encode(salt),
      'security_setup_completed_v1': 'true',
    });
  });

  tearDown(() async {
    old.destroy();
    MediaStorage.debugRoot = null;
    await root.delete(recursive: true);
  });

  test('v2 login makes no conversion, repeated changes preserve rows and files',
      () async {
    final service = SecurityService();
    final controller = testContainer(overrides: [
      securityServiceProvider.overrideWithValue(service),
    ]).read(securitySessionProvider.notifier);
    await controller.load();
    expect(await controller.unlockWithPin('1234'), isTrue);
    expect(await storage.read(key: _record), verifier);
    final current = controller.state.cipher!;
    final files = ['image_photo.jpg', 'voice_memo.m4a'];
    final media = MediaStorage();
    final disk = <String, List<int>>{};
    for (final file in files) {
      await media.writePlainBytes(file, Uint8List.fromList([7, 8, 9]), current);
      disk[file] =
          await File(MediaStorage.resolve(file, encrypted: true)).readAsBytes();
    }
    final journal = EncryptedMemoryRepository(
        store: EncryptedJsonStore(cipher: current),
        plainRepository: FakeMemoryRepository(const []));
    final note = memoryItem('travel', DateTime(2026));
    await journal.replaceAll([note]);
    final raw = (await SharedPreferences.getInstance())
        .getString(EncryptedMemoryRepository.storageKey);
    await controller.setPin('5678');
    expect(controller.state.cipher, same(current));
    expect(await storage.read(key: _salt), isNull);
    expect(await service.verifyPin('1234'), isFalse);
    controller.lock();
    expect(await controller.unlockWithPin('5678'), isTrue);
    await controller.setPin('9087');
    controller.lock();
    expect(await service.verifyPin('5678'), isFalse);
    final fresh = (await SecurityService().unlockWithPin('9087'))!;
    addTearDown(fresh.destroy);
    expect(await fresh.decryptString(encrypted), 'Билеты #отпуск');
    expect(
        (await SharedPreferences.getInstance())
            .getString(EncryptedMemoryRepository.storageKey),
        raw);
    final reopened = EncryptedMemoryRepository(
        store: EncryptedJsonStore(cipher: fresh),
        plainRepository: FakeMemoryRepository(const []));
    expect((await reopened.loadAll()).single.toJson(), note.toJson());
    for (final file in files) {
      expect(
          await File(MediaStorage.resolve(file, encrypted: true)).readAsBytes(),
          disk[file]);
      expect(await media.readPlainBytes(file, fresh), [7, 8, 9]);
    }
  });

  for (final after in [false, true]) {
    test('interrupted credential write, committed=$after', () async {
      final service =
          SecurityService(storage: _InterruptedStorage(after: after));
      final updating = service.changePin('5678', old);
      if (after) {
        await updating;
      } else {
        await expectLater(updating, throwsStateError);
        expect(await storage.read(key: _record), verifier);
        expect(await storage.read(key: _salt), isNotNull);
      }
      final fresh = SecurityService();
      expect(await fresh.verifyPin(after ? '1234' : '5678'), isFalse);
      final key = (await fresh.unlockWithPin(after ? '5678' : '1234'))!;
      addTearDown(key.destroy);
      expect(await key.decryptString(encrypted), 'Билеты #отпуск');
    });
  }

  test('wrong key, duplicate setup and concurrent requests cannot replace PIN',
      () async {
    final service = SecurityService();
    final foreign = AppCipher.random();
    addTearDown(foreign.destroy);
    await expectLater(service.changePin('3456', foreign), throwsStateError);
    await expectLater(service.setPin('3456'), throwsStateError);
    expect(await storage.read(key: _record), verifier);
    final saving = service.changePin('2345', old);
    await expectLater(service.changePin('3456', old), throwsStateError);
    await saving;
    expect(await service.verifyPin('2345'), isTrue);
  });

  test('legacy PIN is migrated only on a correct entry', () async {
    FlutterSecureStorage.setMockInitialValues({'app_pin_v1': '1478'});
    final service = SecurityService();
    expect(await service.verifyPin('0000'), isFalse);
    expect(await storage.read(key: _record), isNull);
    expect(await service.verifyPin('1478'), isTrue);
    expect(await storage.read(key: 'app_pin_v1'), isNull);
    expect(await SecurityService().verifyPin('1478'), isTrue);
  });
}
