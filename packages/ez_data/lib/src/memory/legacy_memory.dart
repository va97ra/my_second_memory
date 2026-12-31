import 'dart:convert';

import 'package:ez_domain/ez_domain.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../security/encrypted_json_store.dart';
import '../storage/checked_preferences.dart';
import '../storage/record_equality.dart';

/// Формат старых версий на устройстве. В вебе это действующее хранилище.
class LegacyMemory {
  static const key = 'memory_items_v1';
  static const migrated = 'memory_items_sqlite_migrated_v1';
  static const starterIds = {
    'starter-event',
    'starter-project',
    'starter-person'
  };
  static const _protectedRemainder = 'encrypted_memory_remainder_v1';

  static List<MemoryItem> decode(String raw) => [
        for (final entry in jsonDecode(raw) as List<dynamic>)
          MemoryItem.fromJson(Map<String, Object?>.from(entry as Map)),
      ];

  /// Если перенос уже был, старый список может содержать удалённые или
  /// изменённые записи. Перечитывать их как новые нельзя. Удалить можно
  /// только подтверждённый дубликат. Неизвестные поля тоже сохраняем.
  static bool isDuplicate(String raw, Iterable<MemoryItem> current) {
    if (raw.isEmpty) return true;
    try {
      final data = jsonDecode(raw) as List<dynamic>;
      final source = <Map<String, Object?>>[];
      final ids = <String>{};
      for (final entry in data) {
        final row = Map<String, Object?>.from(entry as Map);
        final item = MemoryItem.fromJson(row);
        if (starterIds.contains(item.id)) continue;
        final normalized = item.toJson();
        if (!row.keys.every(normalized.containsKey)) return false;
        ids.add(item.id);
        source.add(normalized);
      }
      return sameJsonRows(source, [
        for (final item in current)
          if (ids.contains(item.id)) item.toJson(),
      ]);
    } on Object {
      // Повреждённая копия от завершённого переноса не должна мешать
      // открыть действующую базу или быть принята за пустую.
      return false;
    }
  }

  static Future<void> finish(SharedPreferences prefs, String? raw,
      {required bool remove}) async {
    if (prefs.getString(key) != raw) {
      throw StateError('Legacy notes changed during migration');
    }
    if (prefs.getBool(migrated) != true) {
      await prefs.saveDiaryFlag(migrated, true);
    }
    if (remove && raw != null) {
      if (prefs.getString(key) != raw) {
        throw StateError('Legacy notes changed before cleanup');
      }
      await prefs.removeDiaryValue(key);
    }
  }

  /// Только для нативного хранилища. Когда старый список и база расходятся,
  /// сохраняем исходные байты отдельно под тем же PIN, вне активных записей.
  static Future<void> protectRemainder(
      EncryptedJsonStore store, List<MemoryItem> current) async {
    final prefs = store.preferences ?? await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return;
    if (!isDuplicate(raw, current)) {
      if (!await store.contains(_protectedRemainder)) {
        await store.writeMap(_protectedRemainder, {'source': raw});
      }
      if ((await store.readMap(_protectedRemainder))['source'] != raw) {
        throw StateError('Legacy notes were not secured');
      }
    }
    // Два читателя могут одновременно закончить перенос одного списка.
    if (!prefs.containsKey(key) && prefs.getBool(migrated) == true) return;
    await finish(prefs, raw, remove: true);
  }

  static Future<void> releaseRemainder(EncryptedJsonStore store) async {
    if (!await store.contains(_protectedRemainder)) return;
    final raw = (await store.readMap(_protectedRemainder))['source'] as String;
    final prefs = store.preferences ?? await SharedPreferences.getInstance();
    if (prefs.getBool(migrated) != true) {
      await prefs.saveDiaryFlag(migrated, true);
    }
    if (!prefs.containsKey(key)) await prefs.saveDiaryString(key, raw);
    if (prefs.getString(key) != raw) {
      throw StateError('Conflicting legacy notes');
    }
    await store.remove(_protectedRemainder);
  }
}
