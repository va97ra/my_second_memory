import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'checked_preferences.dart';

import 'entity_list_format.dart';

/// Открытый список вещей одной строкой в SharedPreferences.
class LocalEntityListStore<T> {
  const LocalEntityListStore(this.format);

  final EntityListFormat<T> format;

  Future<List<T>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(format.plainKey);
    if (raw == null || raw.isEmpty) return const [];
    return format.decodeList(jsonDecode(raw) as List<dynamic>);
  }

  Future<void> saveAll(List<T> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.saveDiaryString(
      format.plainKey,
      jsonEncode(format.encodeList(items)),
    );
  }
}
