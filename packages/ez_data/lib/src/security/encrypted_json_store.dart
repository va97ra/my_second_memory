import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../storage/checked_preferences.dart';

import 'app_cipher.dart';

class EncryptedJsonStore {
  const EncryptedJsonStore({
    required this.cipher,
    this.preferences,
  });

  final AppCipher cipher;
  final SharedPreferences? preferences;

  Future<bool> contains(String key) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    return prefs.containsKey(key);
  }

  Future<List<dynamic>> readList(String key) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) {
      return const [];
    }
    final clear = await cipher.decryptString(raw);
    return jsonDecode(clear) as List<dynamic>;
  }

  Future<void> writeList(String key, List<Object?> values) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    final encrypted = await cipher.encryptString(jsonEncode(values));
    await prefs.saveDiaryString(key, encrypted);
  }

  Future<Map<String, Object?>> readMap(String key) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return const {};
    final clear = await cipher.decryptString(raw);
    return Map<String, Object?>.from(jsonDecode(clear) as Map);
  }

  Future<void> writeMap(String key, Map<String, Object?> value) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    final encrypted = await cipher.encryptString(jsonEncode(value));
    await prefs.saveDiaryString(key, encrypted);
  }

  Future<void> remove(String key) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    await prefs.removeDiaryValue(key);
  }
}
