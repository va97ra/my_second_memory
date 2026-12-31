import 'package:ez_core/ez_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Оформление и другие необязательные настройки переживают смену типа.
/// Ошибочное значение остаётся на месте до нового выбора пользователя.
/// Для самого дневника и защиты подмена значений недопустима.
extension OptionalPreference on SharedPreferences {
  T? optionalSetting<T extends Object>(String key) {
    final value = get(key);
    return value is T ? value : null;
  }
}

/// Чтение при запуске, изменения и сброс идут в порядке нажатий.
/// Общая очередь не даёт перезагрузке кэша при отказе затереть соседнюю запись.
final optionalSettingsProvider =
    Provider((ref) => OptionalSettings(SharedPreferences.getInstance));

class OptionalSettings {
  OptionalSettings(this._open);

  final Future<SharedPreferences> Function() _open;
  final _queue = SequentialTaskQueue();

  Future<void> run(Future<void> Function(SharedPreferences) action) =>
      _queue.add(() async => action(await _open()));
}
