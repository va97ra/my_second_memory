import 'package:ez_core/ez_core.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../shared/state/clock_provider.dart';
import '../../../../shared/ui/settings_rows.dart';

class ReminderTimes extends ConsumerWidget {
  const ReminderTimes(this.status, {super.key});
  final ReminderStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final now = ref.watch(minuteProvider);
    final allowed = status.notifications && status.exact;
    final entries = [
      if (status.nextAlarm case final time?)
        (time, strings.alarmNext, Icons.alarm_rounded),
      if (status.nextReminder case final time?)
        (time, strings.alarmReminder, Icons.notifications_none_rounded),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return SettingsSection(
      title: strings.alarmUpcoming,
      children: [
        if (!allowed)
          SettingsRow(
            icon: Icons.notifications_off_outlined,
            color: AppPalette.orange,
            title: strings.alarmBlocked,
            note: Text(strings.alarmBlockedHint),
          ),
        if (status.lastMissed case final missed?)
          SettingsRow(
            icon: Icons.alarm_off_rounded,
            color: AppPalette.orange,
            title: strings.alarmMissed,
            value: DateFormat.MMMd(strings.locale.languageCode)
                .add_Hm()
                .format(missed),
          ),
        if (entries.isEmpty)
          SettingsRow(
            icon: Icons.alarm_add_rounded,
            color: AppPalette.magenta,
            title: strings.alarmNoEvents,
            note: Text(strings.alarmNoEventsHint),
          ),
        for (final (time, label, icon) in entries)
          SettingsRow(
            icon: icon,
            lit: allowed,
            color: AppPalette.magenta,
            title: _date(strings, time, now),
            note: Text(label),
            trailing: Text(
              DateFormat.Hm(strings.locale.languageCode).format(time),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
      ],
    );
  }

  String _date(AppStrings strings, DateTime date, DateTime now) {
    if (DateUtils.isSameDay(date, now)) return strings.today;
    if (DateUtils.isSameDay(date, DateUtils.addDaysToDate(now, 1))) {
      return strings.tomorrow;
    }
    final locale = strings.locale.languageCode;
    return (date.year == now.year
            ? DateFormat.MMMd(locale)
            : DateFormat.yMMMd(locale))
        .format(date);
  }
}
