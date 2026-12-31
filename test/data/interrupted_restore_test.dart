import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/app/local_diary_operations.dart';
import 'package:ezhednevnik_v2/src/app/local_storage_scope_provider.dart';
import 'package:ezhednevnik_v2/src/features/backup/backup.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/backup_test_support.dart';
import '../support/widget_test_harness.dart';

class _Store extends TestLocalStorageScope {
  @override
  RestoreJournal get restoreJournal => const PreferencesRestoreJournal();

  final _memories = _Memories();
  final _finance = _Finance();

  @override
  _Memories get memoryRepository => _memories;
  @override
  _Finance get financeRepository => _finance;
}

class _Memories extends LocalMemoryRepository {
  bool failRollback = false;
  @override
  Future<void> replaceAll(List<MemoryItem> items) async {
    if (failRollback && items.firstOrNull?.id == 'before') {
      throw StateError('Rollback interrupted');
    }
    return super.replaceAll(items);
  }
}

class _Finance extends LocalFinanceRepository {
  bool failImport = false;
  @override
  Future<void> replaceAll(List<FinanceEntry> entries) async {
    if (failImport && entries.firstOrNull?.id == 'incoming') {
      throw StateError('Import interrupted');
    }
    return super.replaceAll(entries);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final date = DateTime(2026, 12, 28, 10, 50, 52, 78, 90);
  BackupRestoreData records(String id) => BackupRestoreData(
        memoryItems: [memoryItem(id, date)],
        accounts: [account(id, date)],
        shiftSchedules: [shiftSchedule(id, date)],
        financeEntries: [financeEntry(id, date)],
      );
  late _Store store;
  late ProviderContainer app;
  late SecuritySessionController session;

  Future<void> start() async {
    store = _Store();
    app = ProviderContainer(overrides: [
      localStorageScopeProvider.overrideWithValue(store),
      securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
    ]);
    session = app.read(securitySessionProvider.notifier);
    await session.load();
  }

  Future<void> replace(String id) => app
      .read(localDiaryOperationsProvider.notifier)
      .exclusive(() => app.read(backupServiceProvider).restore(records(id)));

  Future<void> interrupt() async {
    await replace('before');
    store.memoryRepository.failRollback = true;
    store.financeRepository.failImport = true;
    await expectLater(
        replace('incoming'), throwsA(isA<BackupRollbackException>()));
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await start();
  });
  tearDown(() => app.dispose());

  test('a failed rollback cannot expose a mixed diary to automatic sync',
      () async {
    await interrupt();
    expect(session.state.canReadData, isFalse);
  });

  test('retry stays closed until every previous section is verified', () async {
    await interrupt();
    final snapshot = await store.restoreJournal.read();
    expect(snapshot, isNotNull);
    await expectLater(session.load(), throwsStateError);
    expect(session.state.canReadData, isFalse);
    expect(session.state.recoveryRequired, isTrue);
    expect(await store.restoreJournal.read(), snapshot);
    await expectLater(session.setPin('1234'), throwsStateError);
    store.memoryRepository.failRollback = false;
    await session.load();
    expect(session.state.canReadData, isTrue);
    expect(await store.restoreJournal.read(), isNull);
    final after = await app.read(backupServiceProvider).readRecords();
    expect(after.hasSameRecords(records('before')), isTrue);
  });

  test('restart restores the previous diary before opening and only once',
      () async {
    await interrupt();
    app.dispose();
    await start();
    expect(session.state.canReadData, isTrue);
    final after = await app.read(backupServiceProvider).readRecords();
    expect(after.hasSameRecords(records('before')), isTrue);
    await replace('later');
    app.dispose();
    await start();
    final last = await app.read(backupServiceProvider).readRecords();
    expect(last.hasSameRecords(records('later')), isTrue);
  });
}
