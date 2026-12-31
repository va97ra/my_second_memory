import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_data/ez_data_io.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/backup_test_support.dart';
import '../support/local_storage_test_support.dart';
import '../support/sync_test_support.dart';

void main() {
  final date = DateTime.utc(2026, 12, 20);
  final budget = FinanceBudget(
    id: 'trip',
    name: 'Поездка',
    amount: '30000',
    currencyCode: 'RUB',
    createdAt: date,
    updatedAt: date,
  );
  final linked = FinanceEntry(
    id: 'tickets',
    kind: FinanceEntryKind.expense,
    amount: '1200',
    currencyCode: 'RUB',
    category: 'Билеты',
    occurredOn: date,
    createdAt: date,
    updatedAt: date,
    budgetId: 'trip',
  );

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('upgrade from schema 13 keeps entries and learns the budget link',
      () async {
    final directory = await Directory.systemTemp.createTemp('finance_v13_');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/v13.sqlite');
    final oldDatabase = AppDatabase(NativeDatabase(file));
    await SqliteFinanceRepository(oldDatabase, false)
        .replaceAll([financeEntry('old', date)]);
    await oldDatabase
        .customStatement('ALTER TABLE finance_entries DROP COLUMN budget_id');
    await oldDatabase.customStatement('PRAGMA user_version = 13');
    await oldDatabase.close();

    final database = AppDatabase(NativeDatabase(file));
    addTearDown(database.close);
    final repository = SqliteFinanceRepository(database, false);
    expect((await repository.loadAll()).single.budgetId, isNull);

    await repository.upsertAll([linked]);
    final loaded = await repository.loadAll();
    expect(
        loaded.map((entry) => entry.id), unorderedEquals(['old', 'tickets']));
    expect(
      loaded.singleWhere((entry) => entry.id == 'tickets').budgetId,
      'trip',
    );
  });

  test(
      'a restart after adding budget_id but before recording schema 14 preserves data',
      () async {
    final directory =
        await Directory.systemTemp.createTemp('finance_interrupted_');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/upgrade.sqlite');
    final old = AppDatabase(NativeDatabase(file));
    final original = financeEntry('original', date);
    final repo = SqliteFinanceRepository(old, false);
    await repo.replaceAll([original, linked]);
    final expected = (await repo.loadAll()).map((row) => row.toJson()).toList();
    await old.customStatement('PRAGMA user_version = 13');
    await old.close();

    for (var run = 0; run < 2; run++) {
      final db = AppDatabase(NativeDatabase(file));
      try {
        final rows = await SqliteFinanceRepository(db, false).loadAll();
        expect(rows.map((entry) => entry.toJson()), unorderedEquals(expected));
        final version =
            await db.customSelect('PRAGMA user_version').getSingle();
        expect(version.read<int>('user_version'), 15);
      } finally {
        await db.close();
      }
    }
  });

  test('PIN hides budgets and turning it off brings them back', () async {
    final database = AppDatabase(NativeDatabase.memory());
    final storage = TestLocalStorage(database);
    addTearDown(storage.close);
    const plain = LocalFinanceBudgetRepository();
    await plain.saveBudgets([budget]);
    final cipher = await AppCipher.fromPin(
      pin: '1234',
      salt: List<int>.filled(16, 7),
    );
    addTearDown(cipher.destroy);
    final service = SecurityDataMigrationService(storage);

    await service.encryptPlainData(cipher: cipher);

    expect(await plain.loadBudgets(), isEmpty);
    final encrypted = EncryptedFinanceBudgetRepository(
      store: EncryptedJsonStore(cipher: cipher),
      plainRepository: plain,
      backend: storage.secureEntityBackend,
    );
    expect((await encrypted.loadBudgets()).single.name, 'Поездка');

    await service.decryptToPlainData(cipher);
    expect((await plain.loadBudgets()).single.amount, '30000');
  });

  test('a backup carries budgets and the link of an entry', () async {
    const budgets = LocalFinanceBudgetRepository();
    await budgets.saveBudgets([budget]);
    final finance = FakeFinanceRepository([linked]);
    final service = BackupService(
      memoryRepository: FakeMemoryRepository(const []),
      shiftScheduleRepository: FakeShiftRepository(const []),
      accountRepository: FakeAccountRepository(const []),
      financeRepository: finance,
      financeBudgetRepository: budgets,
    );
    final copy = await service.createBackupJson();
    await budgets.saveBudgets(const []);
    finance.entries = const [];

    await service.restore(await service.parseBackupJson(copy));

    expect((await budgets.loadBudgets()).single.name, 'Поездка');
    expect((await finance.loadAll()).single.budgetId, 'trip');
  });

  test('a backup made before budgets still opens', () async {
    final service = BackupService(
      memoryRepository: FakeMemoryRepository(const []),
      shiftScheduleRepository: FakeShiftRepository(const []),
      accountRepository: FakeAccountRepository(const []),
      financeRepository: FakeFinanceRepository([financeEntry('old', date)]),
    );
    final copy = jsonDecode(await service.createBackupJson())
        as Map<String, Object?>
      ..remove('financeBudgets');

    final parsed = await service.parseBackupJson(jsonEncode(copy));

    expect(parsed.financeBudgets, isEmpty);
    expect(parsed.financeEntries.single.id, 'old');
  });

  group('sync', () {
    final cipher = AppCipher.fromKeyBytes(List.filled(32, 8));

    Future<SyncRunResult> run(
      SyncRemote remote, {
      List<FinanceBudget> budgets = const [],
      Future<void> Function(List<FinanceBudget>)? replace,
      CloudSnapshot? snapshot,
    }) =>
        AppSyncEngine(
          remote: remote,
          cipher: cipher,
          tombstones: MemoryTombstoneStore(),
          snapshot: snapshot,
        ).synchronize(
          memoryItems: const [],
          replaceMemoryItems: (_) async {},
          shiftSchedules: const [],
          replaceShiftSchedules: (_) async {},
          accounts: const [],
          replaceAccounts: (_) async {},
          recurrenceSeries: const [],
          replaceRecurrenceSeries: (_) async {},
          recurrenceExceptions: const [],
          replaceRecurrenceExceptions: (_) async {},
          financeEntries: [linked],
          replaceFinanceEntries: (_) async {},
          toolCalculations: const [],
          replaceToolCalculations: (_) async {},
          financeBudgets: budgets,
          replaceFinanceBudgets: replace,
        );

    test('a budget reaches another device', () async {
      final remote = SyncRemote();
      await run(remote, budgets: [budget]);

      List<FinanceBudget>? received;
      await run(remote, replace: (budgets) async => received = budgets);

      expect(received?.single.name, 'Поездка');
    });

    test('a server without the budget kind still gets everything else',
        () async {
      final remote = _OldServer();

      await expectLater(run(remote, budgets: [budget]), throwsStateError);

      expect(remote.storedEntities.keys, ['finance_entry:tickets']);
    });

    test('budgets go up by themselves once the server learns them', () async {
      final remote = _OldServer();
      final snapshot = CloudSnapshot();
      await expectLater(
        run(remote, budgets: [budget], snapshot: snapshot),
        throwsStateError,
      );

      remote.knowsBudgets = true;
      await run(remote, budgets: [budget], snapshot: snapshot);

      expect(
        remote.storedEntities.keys,
        unorderedEquals([
          'finance_entry:tickets',
          'finance_budget:trip',
          startsWith('finance_budget:entry-link/'),
        ]),
      );
      // Операция второй раз не отправлялась.
      expect(remote.appliedBatches, [1, 2]);
    });
  });
}

/// Сервер, к которому не применили миграцию лимитов: пачку с незнакомым видом
/// он отклоняет целиком.
class _OldServer extends SyncRemote {
  var knowsBudgets = false;

  @override
  Future<void> applyEntities(List<SyncRemoteEntity> entities) async {
    if (!knowsBudgets &&
        entities.any((item) => item.kind == SyncEntityKind.financeBudget)) {
      throw UnsupportedSyncKind();
    }
    await super.applyEntities(entities);
  }
}
