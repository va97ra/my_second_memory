import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/feel/press_feel_settings.dart';
import '../../../app/feel/press_place.dart';
import '../../../shared/state/bool_setting_controller.dart';
import '../../../shared/ui/keycap_grid.dart';
import '../../../shared/ui/keycap_tile.dart';
import '../../../shared/ui/save_feedback.dart';
import '../../../shared/ui/screen_chrome.dart';
import 'widgets/press_labels.dart';
import 'widgets/press_sound_sheet.dart';

/// Чем отвечают нажатия: звук и вибрация целиком и звук каждого места.
class PressesScreen extends ConsumerWidget {
  const PressesScreen({super.key});

  /// По две в ряд на телефоне: под названием видно и звук.
  static const _keyWidth = 150.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final isRu = strings.isRu;
    final sounds = ref.watch(pressSoundsProvider);
    final controller = ref.read(pressSoundsProvider.notifier);
    final audible = ref.watch(pressSoundOnProvider);
    return Scaffold(
      appBar: AppPageAppBar(
        fallbackLocation: '/settings',
        title: Text(strings.presses),
      ),
      body: WarmGradientBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            PageColumn(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  KeycapGrid(
                    minWidth: _keyWidth,
                    children: [
                      _power(
                        ref,
                        key: const ValueKey('press_sound_on'),
                        icon: Icons.volume_up_outlined,
                        label: strings.pressSound,
                        setting: pressSoundOnProvider,
                      ),
                      if (pressHapticsSupported)
                        _power(
                          ref,
                          key: const ValueKey('press_haptics_on'),
                          icon: Icons.vibration_rounded,
                          label: strings.pressHaptics,
                          setting: pressHapticsProvider,
                        ),
                    ],
                  ),
                  KeycapGrid(
                    minWidth: _keyWidth,
                    children: [
                      for (final place in PressPlace.values)
                        KeycapTile(
                          key: ValueKey('press_place_${place.name}'),
                          icon: place.icon,
                          label: place.label(isRu: isRu),
                          value: sounds[place]!.label(isRu: isRu),
                          onTap: audible
                              ? () => showPressSoundSheet(context, ref, place)
                              : null,
                        ),
                      KeycapTile(
                        key: const ValueKey('press_sounds_restore'),
                        icon: Icons.settings_backup_restore_rounded,
                        label: strings.pressSoundsRestore,
                        onTap: audible && controller.changed
                            ? () =>
                                saveWithFeedback(context, controller.restore())
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Включённое остаётся нажатым и горит, как кнопка питания.
  Widget _power(
    WidgetRef ref, {
    required Key key,
    required IconData icon,
    required String label,
    required NotifierProvider<BoolSettingController, bool> setting,
  }) {
    final on = ref.watch(setting);
    return Semantics(
      toggled: on,
      child: KeycapTile(
        key: key,
        icon: icon,
        label: label,
        held: on,
        feel: on ? PressFeel.switchOff : PressFeel.switchOn,
        onTap: () =>
            saveWithFeedback(ref.context, ref.read(setting.notifier).toggle()),
      ),
    );
  }
}
