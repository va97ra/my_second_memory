import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences изменяет кэш до ответа платформы. При отказе нельзя
/// принимать новое значение в кэше за проверенную копию и удалять источник.
extension CheckedPreferences on SharedPreferences {
  Future<void> saveDiaryString(String key, String value) =>
      _checked(() => setString(key, value));

  Future<void> saveDiaryFlag(String key, bool value) =>
      _checked(() => setBool(key, value));

  Future<void> removeDiaryValue(String key) async {
    if (containsKey(key)) await _checked(() => remove(key));
  }

  Future<void> _checked(Future<bool> Function() change) async {
    try {
      if (!await change()) throw StateError('Diary write was rejected');
    } on Object {
      await reload();
      rethrow;
    }
  }
}
