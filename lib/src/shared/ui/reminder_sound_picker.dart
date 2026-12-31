import 'package:flutter/material.dart';

import 'package:ez_core/ez_core.dart';
import 'package:ez_data/ez_data.dart';

import 'keycap_picker_sheet.dart';
import 'rows/choice_row.dart';

Future<ReminderSoundSource?> showReminderSoundSourcePicker(
  BuildContext context,
) {
  final strings = AppStrings.of(context);
  return showKeycapMenu(
    context,
    title: strings.chooseSound,
    options: [
      KeycapOption(
        ReminderSoundSource.system,
        strings.systemMelody,
        icon: Icons.alarm_rounded,
      ),
      KeycapOption(
        ReminderSoundSource.audioFile,
        strings.chooseAudioFile,
        icon: Icons.audio_file_rounded,
        detail: strings.chooseAudioFileSubtitle,
      ),
    ],
  );
}

Future<ReminderSoundSelection?> pickReminderSound(
  BuildContext context,
  ReminderScheduler scheduler, {
  String? currentUri,
}) async {
  final source = await showReminderSoundSourcePicker(context);
  if (source == null || !context.mounted) return null;
  if (source == ReminderSoundSource.audioFile) {
    return scheduler.selectSound(
      currentUri: currentUri,
      source: ReminderSoundSource.audioFile,
    );
  }

  final sounds = await scheduler.systemSounds();
  if (sounds.isEmpty || !context.mounted) {
    throw StateError('No system alarm sounds');
  }
  return showModalBottomSheet<ReminderSoundSelection>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  AppStrings.of(context).systemMelody,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: sounds.length,
                itemBuilder: (context, index) {
                  final sound = sounds[index];
                  final selected = sound.uri == currentUri;
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                    child: ChoiceRow(
                      selected: selected,
                      onTap: () => Navigator.pop(context, sound),
                      child: Text(sound.name),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
