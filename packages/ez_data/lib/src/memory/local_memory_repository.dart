import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../storage/checked_preferences.dart';

import 'package:ez_domain/ez_domain.dart';
import 'legacy_memory.dart';
import 'memory_repository.dart';

class LocalMemoryRepository implements MemoryRepository {
  const LocalMemoryRepository();

  static const storageKey = LegacyMemory.key;

  @override
  Future<List<MemoryItem>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) {
      return const [];
    }

    final items = LegacyMemory.decode(raw);
    final userItems = [
      for (final item in items)
        if (!LegacyMemory.starterIds.contains(item.id)) item,
    ];

    if (userItems.length != items.length) {
      await replaceAll(userItems);
    }

    return userItems;
  }

  @override
  Future<void> upsert(MemoryItem item) async {
    final items = await loadAll();
    await replaceAll([
      for (final existing in items)
        if (existing.id == item.id) item else existing,
      if (!items.any((existing) => existing.id == item.id)) item,
    ]);
  }

  @override
  Future<void> upsertAll(List<MemoryItem> incoming) async {
    if (incoming.isEmpty) return;
    final itemsById = {
      for (final item in await loadAll()) item.id: item,
      for (final item in incoming) item.id: item,
    };
    await replaceAll(itemsById.values.toList());
  }

  @override
  Future<void> delete(String id) => deleteAll([id]);

  @override
  Future<void> deleteAll(List<String> ids) async {
    if (ids.isEmpty) return;
    final removed = ids.toSet();
    await replaceAll([
      for (final item in await loadAll())
        if (!removed.contains(item.id)) item,
    ]);
  }

  @override
  Future<void> replaceAll(List<MemoryItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((item) => item.toJson()).toList());
    await prefs.saveDiaryString(storageKey, encoded);
  }

  @override
  Future<void> close() async {}
}
