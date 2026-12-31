import 'dart:io';

import 'package:drift/native.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_data/ez_data_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/backup_test_support.dart';
import '../support/local_storage_test_support.dart';
import '../support/recurrence_test_support.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('restoring PIN timestamps to SQLite preserves all parts of the backup',
      () async {
    final temp = await Directory.systemTemp.createTemp('diary_restore_');
    addTearDown(() => temp.delete(recursive: true));
    final file = File('${temp.path}/diary.sqlite');
    final before = DateTime.utc(1969, 12, 31, 23, 59, 59, 999, 200);
    final time = DateTime(2026, 12, 30, 12, 41, 5, 895, 568);
    final later = time.add(const Duration(microseconds: 1));
    final (:series, :override) = seriesWithMedia();
    final entry = financeEntry('hotel', time).copyWith(
      occurredOn: before,
      createdAt: time.toUtc(),
      updatedAt: later,
    );
    final note = memoryItem('tickets', time).copyWith(
      remindAt: before,
      updatedAt: later,
    );
    final recurring = series.copyWith(createdAt: time, updatedAt: later);
    final changed = override.copyWith(createdAt: time, updatedAt: later);
    final data = BackupRestoreData(
      memoryItems: [note],
      shiftSchedules: const [],
      accounts: const [],
      financeEntries: [entry],
      recurrenceSeries: [recurring],
      recurrenceExceptions: [changed],
    );
    final storage = TestLocalStorage(AppDatabase(NativeDatabase(file)));
    final restore = BackupService(
      memoryRepository: storage.memoryRepository,
      shiftScheduleRepository: FakeShiftRepository(const []),
      accountRepository: FakeAccountRepository(const []),
      recurrenceRepository: storage.recurrenceRepository,
      recurrenceExceptionRepository: storage.recurrenceExceptionRepository,
      financeRepository: storage.financeRepository,
    );
    try {
      await restore.restore(data);
      await restore.restore(data);
    } finally {
      await storage.close();
    }
    final reopened = TestLocalStorage(AppDatabase(NativeDatabase(file)));
    addTearDown(reopened.close);
    expect((await reopened.memoryRepository.loadAll()).single.toJson(),
        note.toJson());
    expect((await reopened.financeRepository.loadAll()).single.toJson(),
        entry.toJson());
    expect((await reopened.recurrenceRepository.loadAll()).single.toJson(),
        recurring.toJson());
    expect(
        (await reopened.recurrenceExceptionRepository.loadAll())
            .single
            .toJson(),
        changed.toJson());
    final edited = financeEntry('hotel', DateTime(2026, 12, 31));
    await reopened.financeRepository.upsertAll([edited]);
    expect((await reopened.financeRepository.loadAll()).single.toJson(),
        edited.toJson());
  });

  test('schema 13 opens with the same whole seconds, without rewriting rows',
      () async {
    final temp = await Directory.systemTemp.createTemp('diary_upgrade_');
    addTearDown(() => temp.delete(recursive: true));
    final file = File('${temp.path}/old.sqlite');
    final old = TestLocalStorage(AppDatabase(NativeDatabase(file)));
    final time = DateTime(2026, 11, 28, 21, 12, 14);
    final note = memoryItem('n', time);
    final cost = financeEntry('f', time);
    await old.memoryRepository.upsert(note);
    await old.financeRepository.upsertAll([cost]);
    for (final table in [
      'memory_items',
      'finance_entries',
      'recurrence_series_rows',
      'recurrence_occurrence_exception_rows'
    ]) {
      await old.database
          .customStatement('ALTER TABLE $table DROP COLUMN time_details_json');
    }
    await old.database
        .customStatement('ALTER TABLE finance_entries DROP COLUMN budget_id');
    await old.database.customStatement('PRAGMA user_version=13');
    await old.close();
    final migrated = TestLocalStorage(AppDatabase(NativeDatabase(file)));
    addTearDown(migrated.close);
    expect((await migrated.memoryRepository.loadAll()).single.toJson(),
        note.toJson());
    expect((await migrated.financeRepository.loadAll()).single.toJson(),
        cost.toJson());
    final raw = await migrated.database
        .customSelect('SELECT time_details_json FROM memory_items')
        .getSingle();
    expect(raw.data['time_details_json'], isNull);
  });
}
