import 'dart:async';

import 'package:drift/native.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_data/ez_data_io.dart';
import 'package:ezhednevnik_v2/src/app/local_diary_operations.dart';
import 'package:ezhednevnik_v2/src/app/local_storage_scope_provider.dart';
import 'package:ezhednevnik_v2/src/features/backup/backup.dart';
import 'package:ezhednevnik_v2/src/features/finance/finance.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/memory_items.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:ezhednevnik_v2/src/shared/state/notification_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/backup_test_support.dart';
import '../support/local_storage_test_support.dart';
import '../support/memory_items_test_support.dart';

class _Login extends SecurityService {
  final attempted = Completer<AppCipher>();

  @override
  Future<AppCipher?> unlockWithPin(String pin) async {
    final cipher = AppCipher.fromKeyBytes(List.filled(32, 21));
    attempted.complete(cipher);
    return cipher;
  }

  @override
  Future<bool> biometricsEnabled() async => false;

  @override
  Future<bool> transferPending() async => false;
}

class _SuspendedBackend extends DriftSecureEntityBackend {
  _SuspendedBackend(super.database);

  final replaced = Completer<void>();
  final resume = Completer<void>();
  bool delay = false;
  @override
  Future<void> replaceSecureEntities(
      String kind, List<SecureEntityRecord> records) async {
    await super.replaceSecureEntities(kind, records);
    if (delay &&
        !replaced.isCompleted &&
        kind == EncryptedMemoryRepository.entityKind) {
      replaced.complete();
      await resume.future;
    }
  }
}

class _SuspendedStorage extends TestLocalStorage {
  _SuspendedStorage(super.database);
  late final suspended = _SuspendedBackend(database);
  @override
  SecureEntityBackend get secureEntityBackend => suspended;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final date = DateTime(2026, 12, 30, 17, 45, 0, 5, 600);
  BackupRestoreData contents(String id) => BackupRestoreData(
        memoryItems: [memoryItem(id, date)],
        accounts: const [],
        shiftSchedules: const [],
        financeEntries: [financeEntry(id, date)],
      );
  late _SuspendedStorage storage;
  late ProviderContainer container;
  late SecuritySessionController session;
  late _Login service;

  void unlock() {
    session.state = SecuritySessionState(
        setupCompleted: true,
        hasPin: true,
        isUnlocked: true,
        cipher: AppCipher.fromKeyBytes(List.filled(32, 21)));
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = _SuspendedStorage(AppDatabase(NativeDatabase.memory()));
    service = _Login();
    container = ProviderContainer(overrides: [
      securityServiceProvider.overrideWithValue(service),
      localStorageScopeProvider.overrideWithValue(storage),
      notificationServiceProvider.overrideWithValue(FakeReminderScheduler()),
    ]);
    session = container.read(securitySessionProvider.notifier);
    unlock();
    await container.read(backupServiceProvider).restore(contents('before'));
    storage.suspended.delay = true;
  });

  tearDown(() async {
    container.dispose();
    await storage.close();
  });

  Future<void> waitForRecords() async {
    await container.read(memoryItemsLoadProvider.future);
    await container.read(financeEntriesLoadProvider.future);
  }

  for (final cancel in [false, true]) {
    test(
        'a new login waits for replacement and respects a second lock (cancel=$cancel)',
        () async {
      await waitForRecords();
      final backup = container.read(backupServiceProvider);
      final operation = container.read(localDiaryOperationsProvider.notifier);
      final writing =
          operation.exclusive(() => backup.restore(contents('after')));
      await storage.suspended.replaced.future
          .timeout(const Duration(seconds: 4));
      session.lock();
      final login = session.unlockWithPin('test');
      final pendingKey = await service.attempted.future;
      await Future<void>.delayed(Duration.zero);
      expect(session.state.canReadData, isFalse);
      expect(session.state.cipher, isNull);
      if (cancel) session.lock();
      storage.suspended.resume.complete();
      await writing;
      expect(await login, !cancel);
      expect(session.state.canReadData, !cancel);
      expect(pendingKey.isDestroyed, cancel);
      if (cancel) unlock();
      await waitForRecords();
      expect(container.read(memoryItemsControllerProvider).single.id, 'after');
      expect(container.read(financeControllerProvider).single.id, 'after');
    });
  }

  test('restoring without a settings widget invalidates both cached lists',
      () async {
    await waitForRecords();
    expect(container.read(memoryItemsControllerProvider).single.id, 'before');
    final restore =
        container.read(backupServiceProvider).restore(contents('after'));
    await storage.suspended.replaced.future.timeout(const Duration(seconds: 4));
    storage.suspended.resume.complete();
    await restore;
    await waitForRecords();
    expect(container.read(memoryItemsControllerProvider).single.id, 'after');
    expect(container.read(financeControllerProvider).single.id, 'after');
  });

  test(
      'locking after the first replacement lets an accepted restore finish privately',
      () async {
    final service = container.read(backupServiceProvider);
    final previous = service.mediaCipher!;
    final operation = container.read(localDiaryOperationsProvider.notifier);
    final writing =
        operation.exclusive(() => service.restore(contents('after')));
    await storage.suspended.replaced.future.timeout(const Duration(seconds: 4));
    session.lock();
    expect(previous.isDestroyed, isTrue);
    expect(session.state.canReadData, isFalse);
    storage.suspended.resume.complete();
    await writing;
    expect(session.state.canReadData, isFalse);
    expect(await storage.memoryRepository.loadAll(), isEmpty);
    expect(await storage.financeRepository.loadAll(), isEmpty);
    unlock();
    final restored = await container.read(backupServiceProvider).readRecords();
    expect(restored.hasSameRecords(contents('after')), isTrue);
  });
}
