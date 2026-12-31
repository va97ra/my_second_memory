import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'memory_tables.dart';
import 'finance_tables.dart';
import 'tool_data_tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  MemoryItems,
  RecurrenceSeriesRows,
  RecurrenceOccurrenceExceptionRows,
  SecureEntities,
  FinanceEntries,
  ToolDataRows,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 15;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (migrator, from, to) => transaction(() async {
          if (from > to) {
            throw StateError(
                'Cannot downgrade the diary database from $from to $to');
          }
          if (from < 2) {
            await migrator.addColumn(memoryItems, memoryItems.timeMinutes);
          }
          if (from < 3) {
            await migrator.addColumn(
              memoryItems,
              memoryItems.reminderSoundUri,
            );
            await migrator.addColumn(
              memoryItems,
              memoryItems.reminderSoundName,
            );
          }
          if (from < 4) {
            await migrator.createTable(secureEntities);
          }
          if (from < 5) {
            await migrator.addColumn(memoryItems, memoryItems.seriesId);
            await migrator.addColumn(memoryItems, memoryItems.amountMinor);
            await migrator.addColumn(
              memoryItems,
              memoryItems.paymentCategory,
            );
            await migrator.addColumn(memoryItems, memoryItems.birthYear);
            await migrator.addColumn(
              memoryItems,
              memoryItems.isGeneratedOccurrence,
            );
            await migrator.createTable(recurrenceSeriesRows);
          }
          if (from >= 5 && from < 6) {
            await migrator.addColumn(
              recurrenceSeriesRows,
              recurrenceSeriesRows.generatedThrough,
            );
          }
          if (from < 7) {
            if (from >= 5) {
              await migrator.addColumn(
                recurrenceSeriesRows,
                recurrenceSeriesRows.endDate,
              );
              await migrator.addColumn(
                recurrenceSeriesRows,
                recurrenceSeriesRows.historyThrough,
              );
            }
            await migrator.createTable(recurrenceOccurrenceExceptionRows);
          }
          if (from < 8) {
            await migrator.addColumn(memoryItems, memoryItems.isUndated);
          }
          if (from >= 5 && from < 9) {
            await migrator.addColumn(
              recurrenceSeriesRows,
              recurrenceSeriesRows.subscriptionEndDate,
            );
          }
          if (from < 10) {
            await migrator.createTable(financeEntries);
          }
          if (from < 11) {
            await migrator.createTable(toolDataRows);
          }
          if (from < 12) {
            await migrator.addColumn(memoryItems, memoryItems.endMinutes);
          }
          if (from < 13) {
            // Голосовая заметка была одна на запись. Старое поле переносится
            // в список одним запросом: ничего не теряется, а вторая запись
            // голоса больше не затирает первую.
            await migrator.addColumn(memoryItems, memoryItems.voiceNotesJson);
            await customStatement(
              'update memory_items set voice_notes_json = '
              'json_array(json_object('
              "'reference', audio_path, "
              "'durationSeconds', coalesce(audio_duration_seconds, 0))) "
              'where audio_path is not null',
            );
          }
          // До десятой версии таблицы финансов не было: созданная выше, она
          // уже с этой колонкой.
          if (from >= 10 && from < 14) {
            await _ensureColumn(
                migrator, financeEntries, financeEntries.budgetId);
          }
          if (from < 15) {
            // Старые секунды остаются как есть. Уточнения нужны для точной
            // сверки резервных копий при переносе из зашифрованного журнала.
            await _ensureColumn(
                migrator, memoryItems, memoryItems.timeDetailsJson);
            await _ensureColumn(
                migrator, financeEntries, financeEntries.timeDetailsJson);
            await _ensureColumn(migrator, recurrenceSeriesRows,
                recurrenceSeriesRows.timeDetailsJson);
            await _ensureColumn(migrator, recurrenceOccurrenceExceptionRows,
                recurrenceOccurrenceExceptionRows.timeDetailsJson);
          }
          // Схема и её номер фиксируются вместе. Иначе после обрыва Drift
          // повторит уже применённое изменение при следующем запуске.
          await customStatement('PRAGMA user_version = $to');
        }),
      );

  // Уже заполненную колонку нельзя пересоздавать после прерванного ALTER.
  Future<void> _ensureColumn(Migrator migrator, TableInfo table,
      GeneratedColumn<Object> column) async {
    final columns = await customSelect(
      'PRAGMA table_info("${table.actualTableName}")',
    ).get();
    if (!columns.any((row) => row.read<String>('name') == column.$name)) {
      await migrator.addColumn(table, column);
    }
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File(p.join(directory.path, 'ezhednevnik_v2.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
