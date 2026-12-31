import 'dart:async';

import 'package:ez_data/ez_data.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../shared/state/bool_setting_controller.dart';
import '../../shared/state/optional_preference.dart';
import 'press_place.dart';
import 'press_sound.dart';

/// Есть ли у этой системы звук и толчок: настраивать то, чего нет, незачем.
bool get pressHapticsSupported =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
bool get pressSoundSupported =>
    pressHapticsSupported ||
    !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

/// Отвечает ли телефон толчком. Системный выключатель вибрации важнее: его
/// проверяет сам Android.
final pressHapticsProvider = boolSettingProvider(
  storageKey: 'press_haptics_v1',
  initial: true,
);

/// Слышно ли нажатия вообще. Выбранные звуки при этом остаются.
final pressSoundOnProvider = boolSettingProvider(
  storageKey: 'press_sound_on_v1',
  initial: true,
);

/// Каким звуком отвечает каждое место.
final pressSoundsProvider =
    NotifierProvider<PressSoundsController, Map<PressPlace, PressSound>>(
  PressSoundsController.new,
);

class PressSoundsController extends Notifier<Map<PressPlace, PressSound>> {
  static final _usual = Map<PressPlace, PressSound>.unmodifiable({
    for (final place in PressPlace.values) place: place.usual,
  });

  /// Обычные кнопки настраивались раньше остальных мест, и ключ у них короче.
  static String _storageKey(PressPlace place) => place == PressPlace.button
      ? 'press_sound_v1'
      : 'press_sound_${place.name}_v1';

  /// Стоит ли где-нибудь не тот звук, что подобран изначально.
  bool get changed =>
      state.entries.any((entry) => entry.value != entry.key.usual);

  @override
  Map<PressPlace, PressSound> build() {
    unawaited(
        ref.read(optionalSettingsProvider).run((prefs) async => _read(prefs)));
    return _usual;
  }

  void _read(SharedPreferences preferences) {
    if (!ref.mounted) return;
    final names = PressSound.values.asNameMap();
    state = Map.unmodifiable({
      for (final place in PressPlace.values)
        place: names[preferences.optionalSetting<String>(_storageKey(place))] ??
            place.usual,
    });
  }

  Future<void> select(PressPlace place, PressSound sound) =>
      ref.read(optionalSettingsProvider).run((prefs) async {
        await prefs.saveDiaryString(_storageKey(place), sound.name);
        if (ref.mounted) state = Map.unmodifiable({...state, place: sound});
      });

  Future<void> restore() =>
      ref.read(optionalSettingsProvider).run((prefs) async {
        try {
          for (final place in PressPlace.values) {
            await prefs.removeDiaryValue(_storageKey(place));
          }
        } finally {
          // При частичном сбросе показываем только подтверждённые изменения.
          _read(prefs);
        }
      });
}
