import 'package:ez_design/ez_design.dart';
import 'package:ezhednevnik_v2/src/app/theme/app_theme_colors_controller.dart';
import 'package:ezhednevnik_v2/src/app/feel/press_feel_settings.dart';
import 'package:ezhednevnik_v2/src/app/feel/press_place.dart';
import 'package:ezhednevnik_v2/src/app/feel/press_sound.dart';
import 'package:ezhednevnik_v2/src/features/backup/state/last_backup_provider.dart';
import 'package:ezhednevnik_v2/src/features/finance/state/finance_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/provider_test_support.dart';

void main() {
  test('wrong preference types do not block the saved currency or settings',
      () async {
    const old = <String, Object>{
      'press_haptics_v1': 'false',
      'press_sound_v1': 33,
      'last_backup_v1': true,
      'finance_selected_currency_v1': 4,
    };
    SharedPreferences.setMockInitialValues(old);
    final container = testContainer();
    container.read(pressHapticsProvider);
    container.read(pressSoundsProvider);
    container.read(lastBackupProvider);
    await container.read(financeCurrencyProvider.notifier).load();
    expect(container.read(financeCurrencyProvider), 'RUB');
    expect(container.read(pressHapticsProvider), isTrue);
    expect(container.read(pressSoundsProvider)[PressPlace.button],
        PressSound.soft);
    expect(container.read(lastBackupProvider), isNull);
    final prefs = await SharedPreferences.getInstance();
    for (final entry in old.entries) {
      expect(prefs.get(entry.key), entry.value);
    }
  });
  test('a malformed theme leaves the other theme intact', () async {
    SharedPreferences.setMockInitialValues({
      AppThemeColorsController.storageKey:
          '{"notebookLight":9,"notebookDark":{"shifts":{"a":123}}}',
    });
    final colors =
        AppThemeColorsController.read(await SharedPreferences.getInstance());
    expect(colors[AppThemeStyle.notebookLight]!.shifts, isEmpty);
    expect(colors[AppThemeStyle.notebookDark]!.shifts['a']!.toARGB32(), 123);
  });
}
