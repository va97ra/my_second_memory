import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/ui/memory_card/sticker_paper.dart';
import '../../../shared/ui/screen_chrome.dart';
import '../../../shared/ui/settings_rows.dart';
import '../state/production_preferences.dart';

/// Что показывать из производственного календаря: строками, как настройки.
class ProductionPreferencesScreen extends ConsumerWidget {
  const ProductionPreferencesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final settings = ref.watch(productionPreferencesProvider);
    final controller = ref.read(productionPreferencesProvider.notifier);

    SettingsRow row(
      String key,
      IconData icon,
      String title,
      bool value,
      VoidCallback onTap,
    ) =>
        SettingsRow(
          key: ValueKey(key),
          icon: icon,
          color: AppPalette.magenta,
          title: title,
          toggled: value,
          onTap: onTap,
        );

    return Scaffold(
      appBar: AppPageAppBar(
        fallbackLocation: '/settings',
        title: Text(strings.productionCalendar),
        hint: strings.productionSettingsHint,
      ),
      body: WarmGradientBackground(
        child: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  StickerPaper.gridEdge,
                  8,
                  StickerPaper.gridEdge,
                  24,
                ),
                children: [
                  SettingsSection(
                    children: [
                      row(
                        'production_highlight_setting',
                        Icons.format_color_fill_rounded,
                        strings.productionHighlight,
                        settings.highlight,
                        () => controller.update(highlight: !settings.highlight),
                      ),
                      row(
                        'production_weeks_setting',
                        Icons.tag_rounded,
                        strings.productionWeekNumbers,
                        settings.weekNumbers,
                        () => controller.update(
                          weekNumbers: !settings.weekNumbers,
                        ),
                      ),
                      row(
                        'production_progress_setting',
                        Icons.donut_large_rounded,
                        strings.productionShowProgress,
                        settings.showProgress,
                        () => controller.update(
                          showProgress: !settings.showProgress,
                        ),
                      ),
                      row(
                        'production_today_setting',
                        Icons.today_rounded,
                        strings.productionIncludeToday,
                        settings.includeToday,
                        () => controller.update(
                          includeToday: !settings.includeToday,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
