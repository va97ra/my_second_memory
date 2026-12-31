import 'dart:convert';

import 'package:ez_data/ez_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/backup_test_support.dart';

/// Как в плагине, кэш принимает значение ещё до ответа платформы.
class _FailingPreferences extends Fake implements SharedPreferences {
  final disk = <String, String>{};
  final cache = <String, String>{};
  bool failWithException = false;

  @override
  String? getString(String key) => cache[key];

  @override
  bool containsKey(String key) => cache.containsKey(key);

  @override
  Future<bool> setString(String key, String value) async {
    cache[key] = value;
    if (failWithException) throw StateError('disk full');
    return false;
  }

  @override
  Future<bool> remove(String key) async {
    cache.remove(key);
    return false;
  }

  @override
  Future<void> reload() async {
    cache
      ..clear()
      ..addAll(disk);
  }
}

void main() {
  final date = DateTime(2026, 12, 28);
  for (final throws in [false, true]) {
    test('failed write (exception=$throws) keeps the original in both stores',
        () async {
      final prefs = _FailingPreferences()..failWithException = throws;
      final entry = financeEntry('old', date);
      prefs.disk[LocalFinanceRepository.storageKey] =
          jsonEncode([entry.toJson()]);
      await prefs.reload();
      final plain = LocalFinanceRepository(preferences: prefs);
      await expectLater(plain.replaceAll([]), throwsStateError);
      expect((await plain.loadAll()).single.toJson(), entry.toJson());

      final cipher = AppCipher.random();
      addTearDown(cipher.destroy);
      final encrypted = EncryptedFinanceRepository(
        plainRepository: plain,
        store: EncryptedJsonStore(cipher: cipher, preferences: prefs),
      );
      await expectLater(encrypted.loadAll(), throwsStateError);
      expect(prefs.cache, prefs.disk);
      expect((await plain.loadAll()).single.toJson(), entry.toJson());
      expect(prefs.containsKey(EncryptedFinanceRepository.storageKey), isFalse);
    });
  }

  test('a failed removal does not hide a legacy protected entry', () async {
    final prefs = _FailingPreferences();
    final cipher = AppCipher.random();
    addTearDown(cipher.destroy);
    final store = EncryptedJsonStore(cipher: cipher, preferences: prefs);
    const key = EncryptedMemoryRepository.storageKey;
    final items = [memoryItem('n', date).toJson()];
    prefs.disk[key] = await cipher.encryptString(jsonEncode(items));
    await prefs.reload();
    await expectLater(store.remove(key), throwsStateError);
    expect(await store.readList(key), items);
  });
}
