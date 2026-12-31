import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_data/ez_data_io.dart';
import 'package:ezhednevnik_v2/src/app/local_storage_scope_provider.dart';
import 'package:ezhednevnik_v2/src/features/backup/state/backup_providers.dart';
import 'package:ezhednevnik_v2/src/features/security/state/security_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/backup_test_support.dart';
import '../support/local_storage_test_support.dart';
import '../support/recurrence_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late TestLocalStorage storage;
  late ProviderContainer container;
  late BackupService service;
  final media = MediaStorage();
  final date = DateTime(2026, 12, 28, 14, 12, 45, 200, 7);
  final original = BackupRestoreData(
    memoryItems: [
      memoryItem('old', date).copyWith(imagePaths: const ['image_saved.jpg'])
    ],
    shiftSchedules: const [],
    accounts: const [],
    financeEntries: [financeEntry('old', date)],
    media: [
      BackupMediaFile('image_saved.jpg', [1, 2, 3])
    ],
  );
  final imported = BackupRestoreData(
    memoryItems: [
      memoryItem('new', date).copyWith(imagePaths: const ['image_added.jpg'])
    ],
    shiftSchedules: const [],
    accounts: const [],
    financeEntries: [financeEntry('new', date)],
    media: [
      BackupMediaFile('image_added.jpg', [4, 5])
    ],
  );

  void open() {
    storage = TestLocalStorage(
        AppDatabase(NativeDatabase(File('${root.path}/diary.sqlite'))));
    container = ProviderContainer(overrides: [
      localStorageScopeProvider.overrideWithValue(storage),
    ]);
    container.read(securitySessionProvider.notifier).state =
        SecuritySessionState(
            setupCompleted: true,
            hasPin: true,
            isUnlocked: true,
            cipher: AppCipher.fromKeyBytes(List.filled(32, 15)));
    service = container.read(backupServiceProvider);
  }

  Future<void> close() async {
    container.dispose();
    await storage.close();
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    root = await Directory.systemTemp.createTemp('secure_transaction_');
    MediaStorage.debugRoot = root.path;
    open();
  });
  tearDown(() async {
    await close();
    MediaStorage.debugRoot = null;
    await root.delete(recursive: true);
  });

  Future<List<String>> raw() async => (await storage.database
          .customSelect(
              'SELECT encrypted_payload FROM secure_entities ORDER BY row_key')
          .get())
      .map((r) => r.read<String>('encrypted_payload'))
      .toList();

  test('an aborted import rolls back all encrypted rows and only new files',
      () async {
    await service.restore(original);
    final before = await raw();
    expect(before.length, greaterThanOrEqualTo(2));
    await storage.database.customStatement("""
      CREATE TEMP TRIGGER reject_import BEFORE INSERT ON secure_entities
      WHEN NEW.kind = 'finance_entry' BEGIN
        SELECT RAISE(ABORT, 'simulate full disk after note replacement');
      END
    """);
    await expectLater(
        service.restore(imported),
        throwsA(predicate<Object>((e) =>
            e.toString().contains('simulate full disk') &&
            e is! BackupRollbackException)));
    expect(await raw(), before);
    await close();
    open();
    expect((await service.readRecords()).hasSameRecords(original), isTrue);
    expect(await media.readPlainBytes('image_saved.jpg', service.mediaCipher),
        [1, 2, 3]);
    expect(await media.exists('image_added.jpg'), isFalse);
    await service.restore(imported);
    await service.restore(imported);
    expect((await service.readRecords()).hasSameRecords(imported), isTrue);
    expect(await media.readPlainBytes('image_added.jpg', service.mediaCipher),
        [4, 5]);
  });

  test('legacy protected recurrence and exception survive multiple transfers',
      () async {
    final (:series, :override) = seriesWithMedia();
    final cipher = service.mediaCipher!;
    final store = EncryptedJsonStore(cipher: cipher);
    await store
        .writeList(EncryptedRecurrenceRepository.storageKey, [series.toJson()]);
    await store.writeList(
        EncryptedRecurrenceExceptionRepository.storageKey, [override.toJson()]);
    final transfer = SecurityDataMigrationService(storage);
    await transfer.encryptPlainData(cipher: cipher);
    await transfer.encryptPlainData(cipher: cipher);
    expect(await store.contains(EncryptedRecurrenceRepository.storageKey),
        isFalse);
    expect(
        await store.contains(EncryptedRecurrenceExceptionRepository.storageKey),
        isFalse);
    await transfer.decryptToPlainData(cipher);
    expect((await storage.recurrenceRepository.loadAll()).single.toJson(),
        series.toJson());
    expect(
        (await storage.recurrenceExceptionRepository.loadAll()).single.toJson(),
        override.toJson());
    expect(await raw(), isEmpty);
  });

  test(
      'a collision during decryption preserves both original files and records',
      () async {
    await service.restore(original);
    await media.writePlainBytes(
        'image_saved.jpg', Uint8List.fromList([8]), null);
    final before = await raw();
    await expectLater(
        SecurityDataMigrationService(storage)
            .decryptToPlainData(service.mediaCipher!),
        throwsStateError);
    expect(await raw(), before);
    expect(
        await File(MediaStorage.resolve('image_saved.jpg')).readAsBytes(), [8]);
    final encrypted =
        await File(MediaStorage.resolve('image_saved.jpg', encrypted: true))
            .readAsBytes();
    expect(await service.mediaCipher!.decryptBytes(encrypted), [1, 2, 3]);
    expect(await storage.memoryRepository.loadAll(), isEmpty);
  });

  test('when PIN removal fails, no encrypted section has been cleared',
      () async {
    await service.restore(original);
    final cipher = service.mediaCipher!;
    final before = await raw();
    await storage.database.customStatement("""
      CREATE TEMP TRIGGER stop_cleanup BEFORE DELETE ON secure_entities
      WHEN OLD.kind = 'finance_entry' BEGIN
        SELECT RAISE(ABORT, 'disk error during cleanup');
      END
    """);
    final transfer = SecurityDataMigrationService(storage);
    await expectLater(
        transfer.decryptToPlainData(cipher),
        throwsA(predicate<Object>(
            (e) => e.toString().contains('disk error during cleanup'))));
    expect(await raw(), before);
    await close();
    open();
    final retry = SecurityDataMigrationService(storage);
    await retry.encryptPlainData(cipher: service.mediaCipher!);
    expect(await storage.memoryRepository.loadAll(), isEmpty);
    expect(await storage.financeRepository.loadAll(), isEmpty);
    expect(
        await File(MediaStorage.resolve('image_saved.jpg')).exists(), isFalse);
    expect((await service.readRecords()).hasSameRecords(original), isTrue);
    expect(await media.readPlainBytes('image_saved.jpg', service.mediaCipher),
        [1, 2, 3]);
    await retry.decryptToPlainData(service.mediaCipher!);
    expect(await raw(), isEmpty);
    expect((await storage.memoryRepository.loadAll()).single.toJson(),
        original.memoryItems.single.toJson());
    expect((await storage.financeRepository.loadAll()).single.toJson(),
        original.financeEntries.single.toJson());
    expect(await media.readPlainBytes('image_saved.jpg', null), [1, 2, 3]);
  });

  test('different legacy and plain records cannot erase each other', () async {
    final store = EncryptedJsonStore(cipher: service.mediaCipher!);
    const key = EncryptedMemoryRepository.storageKey;
    await store.writeList(key, [original.memoryItems.single.toJson()]);
    await storage.memoryRepository.replaceAll(imported.memoryItems);
    await expectLater(service.readRecords(), throwsStateError);
    expect(await store.readList(key), [original.memoryItems.single.toJson()]);
    expect((await storage.memoryRepository.loadAll()).single.toJson(),
        imported.memoryItems.single.toJson());
    expect(await raw(), isEmpty);
  });
}
