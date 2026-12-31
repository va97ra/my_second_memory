import 'package:ez_core/ez_core.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../shared/ui/settings_rows.dart';

class ReminderAccessRows extends StatelessWidget {
  const ReminderAccessRows(this.status, {required this.open, super.key});
  final ReminderStatus status;
  final ValueChanged<ReminderSetting> open;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final entry = status.unavailableEntry;
    final shift = status.unavailableShift;
    final route = entry != null && entry.isNotEmpty
        ? '/memory/item/${Uri.encodeComponent(entry)}'
        : shift != null && shift.isNotEmpty
            ? '/settings/shifts/item/${Uri.encodeComponent(shift)}'
            : null;
    final affected = [
      if (status.unavailableTitle?.trim().isNotEmpty == true)
        status.unavailableTitle!.trim().replaceAll(RegExp(r'\s+'), ' '),
      if (status.unavailableAt case final at?)
        DateFormat.MMMd(s.locale.languageCode).add_Hm().format(at),
    ].join(' · ');
    return SettingsSection(
      title: s.alarmDevice,
      children: [
        _row(ReminderSetting.notifications, s.alarmNotificationAccess,
            Icons.notifications_none_rounded,
            value: status.notifications ? s.alarmAllowed : s.alarmAllow,
            hint: status.notifications ? null : s.alarmNotifyHint),
        _row(ReminderSetting.exact, s.alarmExactAccess, Icons.alarm_on_rounded,
            value: status.exact ? s.alarmAllowed : s.alarmAllow,
            hint: status.exact ? null : s.alarmExactHint),
        _row(ReminderSetting.sound, s.alarmVolume, Icons.volume_up_outlined,
            value: '${status.volume}%',
            hint: status.volume == 0 ? s.alarmSilence : null),
        if (status.missingDefault)
          _row(ReminderSetting.sound, s.systemAlarmSound,
              Icons.music_off_rounded,
              hint: s.alarmSystemMuted),
        if (status.channel != null)
          _row(ReminderSetting.channels, s.alarmChannel,
              Icons.notifications_off_outlined,
              hint: s.alarmChannelHint),
        if (status.doNotDisturb)
          _row(ReminderSetting.sound, s.alarmDnd,
              Icons.do_not_disturb_on_outlined,
              hint: s.alarmDndHint),
        if (status.fallback)
          SettingsRow(
            icon: Icons.music_note_outlined,
            color: AppPalette.orange,
            title: s.alarmFallback,
            note: Text([if (affected.isNotEmpty) affected, s.alarmFallbackHint]
                .join('\n')),
            onTap: route == null ? null : () => context.push(route),
          ),
        if (status.batteryRestricted)
          _row(ReminderSetting.battery, s.alarmBackground,
              Icons.battery_alert_rounded,
              hint: s.alarmRestricted),
        if (status.autoStart)
          _row(ReminderSetting.autoStart, s.alarmAutoStart,
              Icons.power_settings_new_rounded,
              hint: s.alarmAutoHint, info: true),
      ],
    );
  }

  Widget _row(ReminderSetting target, String title, IconData icon,
      {String? value, String? hint, bool info = false}) {
    return SettingsRow(
      icon: icon,
      color: hint == null || info ? AppPalette.turquoise : AppPalette.orange,
      title: title,
      value: value,
      note: hint != null ? Text(hint) : null,
      onTap: () => open(target),
    );
  }
}
