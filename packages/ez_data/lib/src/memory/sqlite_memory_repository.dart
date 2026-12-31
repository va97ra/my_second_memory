import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:ez_domain/ez_domain.dart' as domain;
import 'package:ez_domain/ez_domain.dart'
    show MemoryStatus, MemoryType, VoiceNote;
import 'package:shared_preferences/shared_preferences.dart';

import '../database/app_database.dart';
import '../database/sqlite_time_details.dart';
import 'legacy_memory.dart';
import 'memory_repository.dart';

class SqliteMemoryRepository implements MemoryRepository {
  SqliteMemoryRepository({
    AppDatabase? database,
    SharedPreferences? legacyPreferences,
    bool closeDatabase = true,
  })  : _database = database ?? AppDatabase(),
        _legacyPreferences = legacyPreferences,
        _closeDatabase = closeDatabase;

  static const legacyStorageKey = LegacyMemory.key;
  static const legacyMigrationKey = LegacyMemory.migrated;

  final AppDatabase _database;
  final SharedPreferences? _legacyPreferences;
  final bool _closeDatabase;

  @override
  Future<List<domain.MemoryItem>> loadAll() async {
    await _migrateLegacyItemsIfNeeded();
    final rows = await _database.select(_database.memoryItems).get();
    final userRows = [
      for (final row in rows)
        if (!LegacyMemory.starterIds.contains(row.id)) row,
    ];

    if (userRows.length != rows.length) {
      await _deleteStarterRows();
    }

    return userRows.map(_fromRow).toList();
  }

  @override
  Future<void> upsert(domain.MemoryItem item) async {
    await _migrateLegacyItemsIfNeeded();
    if (LegacyMemory.starterIds.contains(item.id)) {
      return;
    }
    await _database
        .into(_database.memoryItems)
        .insertOnConflictUpdate(_toCompanion(item));
  }

  @override
  Future<void> upsertAll(List<domain.MemoryItem> items) async {
    await _migrateLegacyItemsIfNeeded();
    final userItems = [
      for (final item in items)
        if (!LegacyMemory.starterIds.contains(item.id)) item,
    ];
    if (userItems.isEmpty) return;
    await _database.batch((batch) {
      batch.insertAllOnConflictUpdate(
        _database.memoryItems,
        userItems.map(_toCompanion).toList(),
      );
    });
  }

  @override
  Future<void> delete(String id) => deleteAll([id]);

  @override
  Future<void> deleteAll(List<String> ids) async {
    if (ids.isEmpty) return;
    await _migrateLegacyItemsIfNeeded();
    await (_database.delete(_database.memoryItems)
          ..where((row) => row.id.isIn(ids)))
        .go();
  }

  @override
  Future<void> replaceAll(List<domain.MemoryItem> items) async {
    await _migrateLegacyItemsIfNeeded();
    final userItems = [
      for (final item in items)
        if (!LegacyMemory.starterIds.contains(item.id)) item,
    ];

    await _database.transaction(() async {
      if (userItems.isEmpty) {
        await _database.delete(_database.memoryItems).go();
      } else {
        final placeholders = List.filled(userItems.length, '?').join(', ');
        await _database.customStatement(
          'DELETE FROM memory_items WHERE id NOT IN ($placeholders)',
          userItems.map((item) => item.id).toList(),
        );
      }

      for (final item in userItems) {
        await _database
            .into(_database.memoryItems)
            .insertOnConflictUpdate(_toCompanion(item));
      }
    });
  }

  @override
  Future<void> close() =>
      _closeDatabase ? _database.close() : Future<void>.value();

  Future<void>? _migration;

  Future<void> _migrateLegacyItemsIfNeeded() =>
      _migration ??= _migrate().catchError((Object error, StackTrace trace) {
        _migration = null;
        Error.throwWithStackTrace(error, trace);
      });

  Future<void> _migrate() async {
    final prefs = _legacyPreferences ?? await SharedPreferences.getInstance();
    final raw = prefs.getString(legacyStorageKey);
    if (raw == null || raw.isEmpty) {
      await LegacyMemory.finish(prefs, raw, remove: true);
      return;
    }

    final completed = prefs.getBool(legacyMigrationKey) == true;
    final incoming =
        completed ? const <domain.MemoryItem>[] : LegacyMemory.decode(raw);
    final verified = await _database.transaction(() async {
      final table = _database.memoryItems;
      final existing = await _database.select(table).get();
      final ids = existing.map((row) => row.id).toSet();
      final inserted = <domain.MemoryItem>[];
      for (final item in incoming) {
        // Повтор после сбоя не имеет права перезаписать отредактированную
        // строку. Уже существующий ID всегда принадлежит действующей базе.
        if (LegacyMemory.starterIds.contains(item.id) || !ids.add(item.id)) {
          continue;
        }
        await _database.into(table).insert(_toCompanion(item));
        inserted.add(item);
      }
      final rows =
          inserted.isEmpty ? existing : await _database.select(table).get();
      final current = {for (final row in rows) row.id: _fromRow(row)};
      for (final item in inserted) {
        if (jsonEncode(current[item.id]?.toJson()) !=
            jsonEncode(item.toJson())) {
          throw StateError('Legacy note migration failed');
        }
      }
      return LegacyMemory.isDuplicate(raw, current.values);
    });
    // Сначала commit, затем отметка и только потом очистка старого списка.
    await LegacyMemory.finish(prefs, raw, remove: verified);
  }

  Future<void> _deleteStarterRows() async {
    await (_database.delete(_database.memoryItems)
          ..where((row) => row.id.isIn(LegacyMemory.starterIds)))
        .go();
  }

  MemoryItemsCompanion _toCompanion(domain.MemoryItem item) {
    return MemoryItemsCompanion(
      timeDetailsJson: Value(SqliteTimeDetails.encode({
        'memoryDate': item.memoryDate,
        'createdAt': item.createdAt,
        'updatedAt': item.updatedAt,
        'remindAt': item.remindAt,
      })),
      id: Value(item.id),
      type: Value(item.type.name),
      title: Value(item.title),
      body: Value(item.body),
      timeMinutes: Value(item.timeMinutes),
      endMinutes: Value(item.endMinutes),
      memoryDate: Value(item.memoryDate),
      createdAt: Value(item.createdAt),
      updatedAt: Value(item.updatedAt),
      status: Value(item.status.name),
      priority: Value(item.priority),
      tagsJson: Value(jsonEncode(item.tags)),
      remindAt: Value(item.remindAt),
      reminderSoundUri: Value(item.reminderSoundUri),
      reminderSoundName: Value(item.reminderSoundName),
      repeatRule: Value(item.repeatRule),
      projectId: Value(item.projectId),
      personIdsJson: Value(jsonEncode(item.personIds)),
      placeId: Value(item.placeId),
      voiceNotesJson: Value(
        jsonEncode([for (final note in item.voiceNotes) note.toJson()]),
      ),
      audioPath: Value(
        item.voiceNotes.isEmpty ? null : item.voiceNotes.first.reference,
      ),
      audioDurationSeconds: Value(
        item.voiceNotes.isEmpty ? null : item.voiceNotes.first.durationSeconds,
      ),
      imagePathsJson: Value(jsonEncode(item.imagePaths)),
      transcript: Value(item.transcript),
      seriesId: Value(item.seriesId),
      amountMinor: Value(item.amountMinor),
      paymentCategory: Value(item.paymentCategory),
      birthYear: Value(item.birthYear),
      isGeneratedOccurrence: Value(item.isGeneratedOccurrence),
      isUndated: Value(item.isUndated),
    );
  }

  domain.MemoryItem _fromRow(MemoryItemRow row) {
    final times = SqliteTimeDetails(row.timeDetailsJson);
    return domain.MemoryItem(
      id: row.id,
      type: MemoryType.values.byName(row.type),
      title: row.title,
      body: row.body,
      timeMinutes: row.timeMinutes,
      endMinutes: row.endMinutes,
      memoryDate: times.read('memoryDate', row.memoryDate),
      createdAt: times.read('createdAt', row.createdAt),
      updatedAt: times.read('updatedAt', row.updatedAt),
      status: MemoryStatus.values.byName(row.status),
      priority: row.priority,
      tags: _decodeStringList(row.tagsJson),
      remindAt: times.optional('remindAt', row.remindAt),
      reminderSoundUri: row.reminderSoundUri,
      reminderSoundName: row.reminderSoundName,
      repeatRule: row.repeatRule,
      projectId: row.projectId,
      personIds: _decodeStringList(row.personIdsJson),
      placeId: row.placeId,
      voiceNotes: _decodeVoiceNotes(row),
      imagePaths: _decodeStringList(row.imagePathsJson),
      transcript: row.transcript,
      seriesId: row.seriesId,
      amountMinor: row.amountMinor,
      paymentCategory: row.paymentCategory,
      birthYear: row.birthYear,
      isGeneratedOccurrence: row.isGeneratedOccurrence,
      isUndated: row.isUndated,
    );
  }

  /// Голосовые заметки строки.
  ///
  /// Список появился в 1.1.0. У строк, записанных раньше, его нет — тогда
  /// берётся одиночное поле, каким оно и было. Условие уйдёт вместе со
  /// старыми колонками.
  List<VoiceNote> _decodeVoiceNotes(MemoryItemRow row) {
    final encoded = row.voiceNotesJson;
    if (encoded != null && encoded.isNotEmpty) {
      return [
        for (final note in jsonDecode(encoded) as List<dynamic>)
          VoiceNote.fromJson(Map<String, Object?>.from(note as Map)),
      ];
    }
    if (row.audioPath case final reference?) {
      return [
        VoiceNote(
          reference: reference,
          durationSeconds: row.audioDurationSeconds ?? 0,
        ),
      ];
    }
    return const [];
  }

  List<String> _decodeStringList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.cast<String>();
  }
}
