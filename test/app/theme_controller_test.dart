import 'package:ez_design/ez_design.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ezhednevnik_v2/src/app/theme/app_theme_controller.dart';
import 'package:ezhednevnik_v2/src/app/theme/app_theme_colors_controller.dart';
import 'package:ezhednevnik_v2/src/app/theme/app_content_font_controller.dart';
import '../support/provider_test_support.dart';

void main() {
  for (final (label, read) in <(String, Object Function(SharedPreferences))>[
    ('theme', AppThemeController.readInitialStyle),
    ('font', AppContentFontController.readInitialStyle),
    ('colors', (p) => AppThemeColorsController.read(p).length),
  ]) {
    test('malformed $label preference cannot block the first frame', () async {
      SharedPreferences.setMockInitialValues({});
      final expected = read(await SharedPreferences.getInstance());
      SharedPreferences.setMockInitialValues({
        AppContentFontController.storageKey: 4,
        AppThemeController.storageKey: true,
        AppThemeController.legacyLightKey: 'unreadable',
        AppThemeColorsController.storageKey: 1,
      });
      final preferences = await SharedPreferences.getInstance();
      expect(read(preferences), expected);
      expect(preferences.getKeys(), hasLength(4));
    });
  }
  test('a valid previous dark setting survives a broken new one', () async {
    SharedPreferences.setMockInitialValues({
      AppThemeController.storageKey: 3,
      AppThemeController.legacyLightKey: false
    });
    expect(
        AppThemeController.readInitialStyle(
            await SharedPreferences.getInstance()),
        AppThemeStyle.notebookDark);
  });
  test('removed screen themes fall back to the dark theme', () async {
    SharedPreferences.setMockInitialValues(
        {AppThemeController.storageKey: 'cyberpunk'});
    final preferences = await SharedPreferences.getInstance();
    expect(AppThemeController.readInitialStyle(preferences),
        AppThemeStyle.notebookDark);
    final controller = testContainer(overrides: [
      appThemeControllerProvider
          .overrideWith(() => AppThemeController(preferences: preferences))
    ]).read(appThemeControllerProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    expect(controller.state, AppThemeStyle.notebookDark);
  });
  test('theme choice is saved and restored', () async {
    SharedPreferences.setMockInitialValues({});

    final controller =
        testContainer().read(appThemeControllerProvider.notifier);
    await controller.setStyle(AppThemeStyle.notebookDark);

    expect(controller.state, AppThemeStyle.notebookDark);
    expect(
      (await SharedPreferences.getInstance()).getString('app_theme_style_v2'),
      'notebookDark',
    );

    final restored = testContainer().read(appThemeControllerProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    expect(restored.state, AppThemeStyle.notebookDark);
  });

  test('legacy light theme choice migrates to the light notebook', () async {
    SharedPreferences.setMockInitialValues({'app_light_theme_v1': true});

    final controller =
        testContainer().read(appThemeControllerProvider.notifier);
    await Future<void>.delayed(Duration.zero);

    expect(controller.state, AppThemeStyle.notebookLight);
  });

  test('the retired flat themes migrate by brightness', () {
    expect(AppThemeStyle.fromStorage('light'), AppThemeStyle.notebookLight);
    expect(AppThemeStyle.fromStorage('notebook'), AppThemeStyle.notebookLight);
    expect(AppThemeStyle.fromStorage('dark'), AppThemeStyle.notebookDark);
    expect(AppThemeStyle.fromStorage('nonsense'), isNull);
  });

  test('fresh install uses the controller default style', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();

    expect(
      AppThemeController.readInitialStyle(preferences),
      AppThemeController.defaultStyle,
    );
  });
}
