import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_data/ez_data_io.dart';
import 'package:ezhednevnik_v2/src/app/local_diary_operations.dart';
import 'package:ezhednevnik_v2/src/app/local_storage_scope_provider.dart';
import 'package:ezhednevnik_v2/src/features/backup/state/backup_providers.dart';
import 'package:ezhednevnik_v2/src/features/security/state/security_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/backup_test_support.dart';
import '../support/local_storage_test_support.dart';

class _FailBeforeRemoval extends SecurityService {
  @override
  Future<void> clearPin() =>
      Future.error(StateError('Power lost before PIN removal'));
}

class _DelayedRemoval extends SecurityService {
  final removing = Completer<void>();
  final resume = Completer<void>();
  final pendingLogin = Completer<AppCipher>();

  @override
  Future<void> clearPin() async {
    removing.complete();
    await resume.future;
    await super.clearPin();
  }

  @override
  Future<AppCipher?> unlockWithPin(String pin) async {
    final cipher = await super.unlockWithPin(pin);
    if (removing.isCompleted && cipher != null) pendingLogin.complete(cipher);
    return cipher;
  }
}

class _DelayedTransfer extends SecurityDataMigrationService {
  _DelayedTransfer(super.storage);
  final started = Completer<void>();
  final resume = Completer<void>();
  @override
  Future<void> encryptPlainData({required AppCipher cipher}) async {
    started.complete();
    await resume.future;
    await super.encryptPlainData(cipher: cipher);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late TestLocalStorage storage;
  late SecurityService security;
  late SecuritySessionController session;
  late ProviderContainer container;
  late _DelayedTransfer delayed;
  final media = MediaStorage();
  final date = DateTime(2026, 12, 28, 16, 17, 39, 189, 430);
  const photo = 'image_transfer.jpg';
  final content = Uint8List.fromList([83, 54, 209, 98]);
  final data = BackupRestoreData(
    memoryItems: [
      memoryItem('old', date).copyWith(imagePaths: const [photo])
    ],
    shiftSchedules: const [],
    accounts: const [],
    financeEntries: [financeEntry('cost', date)],
  );

  Future<void> open({SecurityService? service, bool delay = false}) async {
    security = service ?? SecurityService();
    storage = TestLocalStorage(
        AppDatabase(NativeDatabase(File('${root.path}/diary.sqlite'))));
    delayed = _DelayedTransfer(storage);
    container = ProviderContainer(overrides: [
      localStorageScopeProvider.overrideWithValue(storage),
      securityServiceProvider.overrideWithValue(security),
      if (delay)
        securityDataMigrationServiceProvider.overrideWithValue(delayed),
    ]);
    session = container.read(securitySessionProvider.notifier);
    expect(session.state.canReadData, isFalse);
    await session.load();
  }

  Future<void> close() async {
    container.dispose();
    await storage.close();
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues(
        {'security_setup_completed_v1': 'true'});
    root = await Directory.systemTemp.createTemp('pin_transfer_');
    MediaStorage.debugRoot = root.path;
    await open();
    await container.read(backupServiceProvider).restore(data);
    await media.writePlainBytes(photo, content, null);
  });

  tearDown(() async {
    await close();
    MediaStorage.debugRoot = null;
    await root.delete(recursive: true);
  });

  Future<void> verify({required bool encrypted}) async {
    expect(session.state.canReadData, isTrue);
    expect(await security.transferPending(), isFalse);
    expect(session.state.hasPin, encrypted);
    expect(await security.hasPin(), encrypted);
    final copy = container.read(backupServiceProvider);
    expect((await copy.readRecords()).hasSameRecords(data), isTrue);
    expect(await media.readPlainBytes(photo, session.state.cipher), content);
    expect(await File(MediaStorage.resolve(photo)).exists(), !encrypted);
    expect(await File(MediaStorage.resolve(photo, encrypted: true)).exists(),
        encrypted);
    if (encrypted) {
      expect(await storage.memoryRepository.loadAll(), isEmpty);
      expect(await storage.financeRepository.loadAll(), isEmpty);
    } else {
      expect(
          await storage.database.select(storage.database.secureEntities).get(),
          isEmpty);
    }
  }

  test('enabling waits for verified data before publishing the key', () async {
    await close();
    await open(delay: true);
    final saving = session.setPin('1472');
    await expectLater(session.setPin('7456'), throwsStateError);
    await delayed.started.future.timeout(const Duration(seconds: 10));
    expect(session.state.cipher, isNull);
    expect(session.state.isUnlocked, isFalse);
    expect(container.read(localDiaryOperationsProvider), isTrue);
    expect(await security.transferPending(), isTrue);
    delayed.resume.complete();
    await saving;
    await verify(encrypted: true);
    expect(container.read(localDiaryOperationsProvider), isFalse);
    expect(await session.disablePin('0000'), isFalse);
    await verify(encrypted: true);
    expect(await session.disablePin('1472'), isTrue);
    await verify(encrypted: false);
    await close();
    await open();
    await verify(encrypted: false);
  });

  test('a restart after encrypting only notes finishes finance and media',
      () async {
    await storage.database.customStatement("""
      CREATE TEMP TRIGGER abort_pin BEFORE INSERT ON secure_entities
      WHEN NEW.kind = 'finance_entry' BEGIN
        SELECT RAISE(ABORT, 'interrupt after notes');
      END
    """);
    await expectLater(
        session.setPin('1472'),
        throwsA(predicate<Object>(
            (e) => e.toString().contains('interrupt after notes'))));
    expect(await security.transferPending(), isTrue);
    expect(session.state.canReadData, isFalse);
    expect(await storage.memoryRepository.loadAll(), isEmpty);
    expect(await storage.financeRepository.loadAll(), isNotEmpty);
    await close();
    await open();
    expect(await session.unlockWithPin('0000'), isFalse);
    expect(await security.transferPending(), isTrue);
    expect(await session.unlockWithPin('1472'), isTrue);
    await verify(encrypted: true);
    session.lock();
    expect(await session.unlockWithPin('1472'), isTrue);
    await verify(encrypted: true);
  });

  test('a login in flight cannot restore a key after removing the PIN',
      () async {
    await session.setPin('1472');
    await close();
    final service = _DelayedRemoval();
    await open(service: service);
    expect(await session.unlockWithPin('1472'), isTrue);
    final removal = session.disablePin('1472');
    await service.removing.future.timeout(const Duration(seconds: 10));
    session.lock();
    final login = session.unlockWithPin('1472');
    final pendingKey =
        await service.pendingLogin.future.timeout(const Duration(seconds: 10));
    expect(session.state.canReadData, isFalse);
    service.resume.complete();
    expect(await removal, isTrue);
    expect(await login, isFalse);
    expect(pendingKey.isDestroyed, isTrue);
    await verify(encrypted: false);
    await close();
    await open();
    await verify(encrypted: false);
  });

  test('interrupted PIN removal is protected again on restart', () async {
    await session.setPin('1472');
    await close();
    await open(service: _FailBeforeRemoval());
    expect(await session.unlockWithPin('1472'), isTrue);
    await expectLater(session.disablePin('1472'), throwsStateError);
    expect(session.state.canReadData, isFalse);
    expect(await security.transferPending(), isTrue);
    expect(await File(MediaStorage.resolve(photo)).exists(), isTrue);
    await close();
    await open();
    expect(await session.unlockWithPin('1472'), isTrue);
    await verify(encrypted: true);
    expect(await session.disablePin('1472'), isTrue);
    await verify(encrypted: false);
  });
}
