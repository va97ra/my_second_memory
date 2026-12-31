import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/feel/press_feel_settings.dart';
import '../../../../app/locale/app_locale_controller.dart';
import '../../../../app/theme/app_content_font_controller.dart';
import '../../../../app/theme/app_theme_controller.dart';
import '../../../../navigation/page_navigation.dart';
import '../../../../platform/windows/windows_startup_controller.dart';
import '../../../../shared/state/app_hints_provider.dart';
import '../../../../shared/ui/memory_card/sticker_paper.dart';
import '../../../../shared/ui/section_label.dart';
import '../../../../shared/ui/settings_rows.dart';
import 'content_font_picker_sheet.dart';
import 'settings_theme_tile.dart';
import 'windows_startup_row.dart';

/// Как приложение выглядит и отвечает: тема, шрифт записей, язык, подсказки,
/// звук и вибрация.
class AppearanceSettingsSection extends ConsumerWidget {
  const AppearanceSettingsSection({super.key});

  static const _color = AppPalette.violet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final isRu = strings.isRu;
    final current = ref.watch(appThemeControllerProvider);
    final contentFont = ref.watch(appContentFontControllerProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(strings.appearance),
        Row(
          spacing: StickerPaper.gridGap,
          children: [
            for (final style in AppThemeStyle.available)
              Expanded(
                child: SettingsThemeTile(
                  style: style,
                  selected: style == current,
                  isRu: isRu,
                ),
              ),
          ],
        ),
        const SizedBox(height: StickerPaper.gridGap),
        SettingsSection(
          children: [
            SettingsRow(
              icon: AppIcons.font,
              color: _color,
              title: strings.settingsRecordFont,
              value: contentFont.label,
              onTap: () => _pickFont(context, ref, contentFont, isRu),
            ),
            SettingsRow(
              key: const ValueKey('settings_language'),
              icon: AppIcons.language,
              color: _color,
              title: strings.language,
              value: isRu ? 'Русский' : 'English',
              onTap: () => _toggleLocale(ref, isRu),
            ),
            SettingsSwitchRow(
              icon: AppIcons.hints,
              color: _color,
              title: strings.settingsHints,
              setting: appHintsProvider,
            ),
            if (pressSoundSupported)
              SettingsRow(
                key: const ValueKey('settings_presses'),
                icon: Icons.touch_app_outlined,
                color: _color,
                title: strings.presses,
                value: _presses(ref, strings),
                onTap: () => context.openPage('/settings/presses'),
              ),
            if (ref.watch(windowsDesktopPlatformProvider).isSupported)
              WindowsStartupRow(
                color: _color,
                state: ref.watch(windowsStartupControllerProvider),
              ),
          ],
        ),
      ],
    );
  }

  String _presses(WidgetRef ref, AppStrings strings) {
    final sound = ref.watch(pressSoundOnProvider);
    final haptics = pressHapticsSupported && ref.watch(pressHapticsProvider);
    if (sound && haptics) return strings.pressesSoundAndHaptics;
    if (sound) return strings.pressSound;
    return haptics ? strings.pressHaptics : strings.pressesOff;
  }

  void _toggleLocale(WidgetRef ref, bool isRu) {
    final controller = ref.read(appLocaleControllerProvider.notifier);
    isRu ? controller.setEnglish() : controller.setRussian();
  }

  Future<void> _pickFont(
    BuildContext context,
    WidgetRef ref,
    AppContentFontStyle current,
    bool isRu,
  ) async {
    final selected = await showContentFontPickerSheet(
      context: context,
      selected: current,
      isRu: isRu,
    );
    if (selected == null || !context.mounted) return;
    await ref
        .read(appContentFontControllerProvider.notifier)
        .setStyle(selected);
  }
}
