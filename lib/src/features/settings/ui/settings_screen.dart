import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/state/clock_provider.dart';
import '../../../shared/ui/memory_card/sticker_paper.dart';
import '../../../shared/ui/screen_chrome.dart';
import '../../backup/backup.dart';
import 'widgets/app_links_section.dart';
import 'widgets/appearance_settings_section.dart';
import 'widgets/calendar_settings_section.dart';
import 'widgets/data_settings_section.dart';
import 'widgets/settings_safety_card.dart';

/// Настройки: целы ли данные, вид и отклик, календарь, архив.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final lastBackup = ref.watch(lastBackupProvider);

    return WarmGradientBackground(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: PageColumn(
              child: MainPageHeader(
                title: strings.settings,
                live: lastBackup == null
                    ? strings.settingsSuggestBackup
                    : isBackupStale(lastBackup, ref.watch(minuteProvider))
                        ? strings.settingsBackupStale
                        : strings.settingsBackupFresh,
                hint: strings.settingsPageHint,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: PageColumn(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  StickerPaper.gridEdge,
                  0,
                  StickerPaper.gridEdge,
                  20,
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Appear(child: SettingsSafetyCard()),
                    Appear(order: 1, child: AppearanceSettingsSection()),
                    Appear(order: 2, child: CalendarSettingsSection()),
                    Appear(order: 3, child: DataSettingsSection()),
                    SizedBox(height: StickerPaper.gridGap * 2),
                    AppLinksSection(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
