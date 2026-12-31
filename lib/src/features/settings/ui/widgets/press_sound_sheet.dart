import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/feel/press_feel_host.dart';
import '../../../../app/feel/press_feel_settings.dart';
import '../../../../app/feel/press_place.dart';
import '../../../../app/feel/press_sound.dart';
import '../../../../shared/ui/keycap_grid.dart';
import '../../../../shared/ui/keycap_tile.dart';
import '../../../../shared/ui/save_feedback.dart';
import '../../../../shared/ui/section_label.dart';
import 'press_labels.dart';

/// Каким звуком отвечает [place]. Лист не закрывается от нажатия: звуки
/// слушают подряд, и последний прозвучавший остаётся выбранным.
Future<void> showPressSoundSheet(
  BuildContext context,
  WidgetRef ref,
  PressPlace place,
) {
  ref.read(pressFeedbackProvider).prepareAll();
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => PressSoundSheet(place: place),
  );
}

class PressSoundSheet extends ConsumerWidget {
  const PressSoundSheet({required this.place, super.key});

  final PressPlace place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isRu = AppStrings.of(context).isRu;
    final selected = ref.watch(pressSoundsProvider)[place];
    final feedback = ref.watch(pressFeedbackProvider);
    Widget key(PressSound sound) => PressFeedbackScope(
          feedback: feedback.sample(sound),
          child: KeycapTile(
            key: ValueKey('press_sound_${sound.name}'),
            label: sound.label(isRu: isRu),
            held: sound == selected,
            onTap: () => saveWithFeedback(context,
                ref.read(pressSoundsProvider.notifier).select(place, sound)),
          ),
        );
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Text(
                    place.label(isRu: isRu),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                SizedBox(width: 120, child: key(PressSound.off)),
              ],
            ),
            for (final family in PressSoundFamily.values)
              if (family.label(isRu: isRu) case final title?) ...[
                SectionLabel(title),
                KeycapGrid(
                  children: [
                    for (final sound in PressSound.values)
                      if (sound.family == family) key(sound),
                  ],
                ),
              ],
          ],
        ),
      ),
    );
  }
}
