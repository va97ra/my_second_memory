import 'package:ezhednevnik_v2/src/app/feel/press_feel_settings.dart';
import 'package:ezhednevnik_v2/src/app/feel/press_place.dart';
import 'package:ezhednevnik_v2/src/app/feel/press_sound.dart';
import 'package:ezhednevnik_v2/src/shared/state/optional_preference.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/provider_test_support.dart';

class _Settings extends Fake implements SharedPreferences {
  final disk = <String, Object>{
    'press_sound_v1': 'off',
    'press_sound_page_v1': 'cup',
    'press_sound_on_v1': false,
  };
  late final cache = Map.of(disk);
  String? reject;

  @override
  Object? get(String key) => cache[key];

  @override
  bool containsKey(String key) => cache.containsKey(key);

  @override
  Future<void> reload() async {
    cache
      ..clear()
      ..addAll(disk);
  }

  Future<bool> _save(String key, Object? value) async {
    if (value == null) {
      cache.remove(key);
    } else {
      cache[key] = value;
    }
    if (key == reject) return false;
    disk
      ..clear()
      ..addAll(cache);
    return true;
  }

  @override
  Future<bool> remove(String key) => _save(key, null);

  @override
  Future<bool> setString(String key, String value) => _save(key, value);

  @override
  Future<bool> setBool(String key, bool value) => _save(key, value);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
      'последний выбор во время сброса совпадает с результатом после перезапуска',
      () async {
    SharedPreferences.setMockInitialValues({
      'press_sound_v1': 'off',
      'press_sound_day_v1': 'cup',
      'press_sound_page_v1': 'off',
    });
    final first = testContainer();
    first.read(pressSoundsProvider);
    await Future<void>.delayed(Duration.zero);
    final controller = first.read(pressSoundsProvider.notifier);
    await Future.wait([
      controller.restore(),
      controller.select(PressPlace.page, PressSound.marimba),
    ]);
    final expected = first.read(pressSoundsProvider);
    expect(expected[PressPlace.page], PressSound.marimba);
    expect(expected[PressPlace.day], PressPlace.day.usual);
    final next = testContainer();
    next.read(pressSoundsProvider);
    await Future<void>.delayed(Duration.zero);
    expect(next.read(pressSoundsProvider), expected);
  });
  test('отказ записи не меняет выбор и не блокирует следующий звук', () async {
    final prefs = _Settings()..reject = 'press_sound_v1';
    final app = testContainer(overrides: [
      optionalSettingsProvider
          .overrideWithValue(OptionalSettings(() async => prefs)),
    ]);
    final controller = app.read(pressSoundsProvider.notifier);
    await expectLater(controller.select(PressPlace.button, PressSound.marimba),
        throwsStateError);
    expect(app.read(pressSoundsProvider)[PressPlace.button], PressSound.off);
    expect(prefs.cache, prefs.disk);
    prefs.reject = null;
    await controller.select(PressPlace.button, PressSound.marimba);
    expect(
        app.read(pressSoundsProvider)[PressPlace.button], PressSound.marimba);
    expect(prefs.disk['press_sound_v1'], 'marimba');
  });

  test('ошибка в середине сброса оставляет на экране фактические значения',
      () async {
    final prefs = _Settings()..reject = 'press_sound_page_v1';
    final app = testContainer(overrides: [
      optionalSettingsProvider
          .overrideWithValue(OptionalSettings(() async => prefs)),
    ]);
    final controller = app.read(pressSoundsProvider.notifier);
    await expectLater(controller.restore(), throwsStateError);
    expect(app.read(pressSoundsProvider)[PressPlace.button],
        PressPlace.button.usual);
    expect(app.read(pressSoundsProvider)[PressPlace.page], PressSound.cup);
    expect(prefs.cache, prefs.disk);
    expect(controller.changed, isTrue);
    prefs.reject = null;
    await controller.restore();
    expect(controller.changed, isFalse);
  });

  test(
      'двойное переключение при запуске и следующий отказ сохраняют выключенный звук',
      () async {
    final prefs = _Settings();
    final app = testContainer(overrides: [
      optionalSettingsProvider
          .overrideWithValue(OptionalSettings(() async => prefs)),
    ]);
    final controller = app.read(pressSoundOnProvider.notifier);
    await Future.wait([controller.toggle(), controller.toggle()]);
    expect(app.read(pressSoundOnProvider), isFalse);
    expect(prefs.disk['press_sound_on_v1'], isFalse);
    prefs.reject = 'press_sound_on_v1';
    await expectLater(controller.toggle(), throwsStateError);
    expect(app.read(pressSoundOnProvider), isFalse);
    expect(prefs.cache, prefs.disk);
    prefs.reject = null;
    await controller.toggle();
    expect(app.read(pressSoundOnProvider), isTrue);
    expect(prefs.disk['press_sound_on_v1'], isTrue);
  });
}
