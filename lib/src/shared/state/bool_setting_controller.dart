import 'dart:async';

import 'package:ez_data/ez_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'optional_preference.dart';

/// Переключатель настройки, который помнит себя между запусками.
///
/// До того как значение прочитано с диска, действует [initial]: экран уже
/// строится, а чтение асинхронное.
class BoolSettingController extends Notifier<bool> {
  BoolSettingController({required this.storageKey, required this.initial});

  final String storageKey;
  final bool initial;

  @override
  bool build() {
    unawaited(ref.read(optionalSettingsProvider).run((prefs) async {
      if (ref.mounted) {
        state = prefs.optionalSetting<bool>(storageKey) ?? initial;
      }
    }));
    return initial;
  }

  Future<void> toggle() => _write(null);

  Future<void> setEnabled(bool enabled) => _write(enabled);

  Future<void> _write(bool? enabled) =>
      ref.read(optionalSettingsProvider).run((prefs) async {
        final value =
            enabled ?? !(prefs.optionalSetting<bool>(storageKey) ?? initial);
        await prefs.saveDiaryFlag(storageKey, value);
        if (ref.mounted) state = value;
      });
}

/// Провайдер настройки-переключателя: ключ хранения и значение по умолчанию.
NotifierProvider<BoolSettingController, bool> boolSettingProvider({
  required String storageKey,
  required bool initial,
}) {
  return NotifierProvider<BoolSettingController, bool>(
    () => BoolSettingController(storageKey: storageKey, initial: initial),
  );
}
