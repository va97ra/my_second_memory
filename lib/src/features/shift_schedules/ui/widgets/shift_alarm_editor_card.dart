import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/settings_rows.dart';

/// Один будильник смены: включение, а у включённого ещё время и звук.
class ShiftAlarmEditorCard extends StatelessWidget {
  const ShiftAlarmEditorCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.alarm,
    required this.onToggle,
    required this.onPickTime,
    required this.onPickSound,
  });

  final String title;
  final String subtitle;
  final ShiftAlarm alarm;
  final ValueChanged<bool> onToggle;
  final VoidCallback onPickTime;
  final VoidCallback onPickSound;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        SettingsRow(
          icon: Icons.alarm_rounded,
          color: Theme.of(context).colorScheme.primary,
          title: title,
          note: Text(subtitle),
          lit: alarm.isEnabled,
          toggled: alarm.isEnabled,
          onTap: () => onToggle(!alarm.isEnabled),
        ),
        if (alarm.isEnabled) ...[
          SettingsRow(
            icon: Icons.schedule_rounded,
            color: Theme.of(context).colorScheme.primary,
            title: strings.time,
            value: formatMinutesOfDay(alarm.timeMinutes),
            onTap: onPickTime,
          ),
          SettingsRow(
            icon: Icons.music_note_rounded,
            color: Theme.of(context).colorScheme.primary,
            title: strings.chooseSound,
            value: alarm.soundName ?? strings.systemAlarmSound,
            onTap: onPickSound,
          ),
        ],
      ],
    );
  }
}
