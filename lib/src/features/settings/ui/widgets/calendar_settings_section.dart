import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../navigation/page_navigation.dart';
import '../../../../shared/state/notification_providers.dart';
import '../../../../shared/ui/settings_rows.dart';
import '../../../calendar/calendar.dart';
import '../../../shift_schedules/shift_schedules.dart';

/// Что видно в календаре: праздники, производственный календарь и смены.
class CalendarSettingsSection extends ConsumerWidget {
  const CalendarSettingsSection({super.key});

  static const _color = AppPalette.magenta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);

    return SettingsSection(
      title: strings.calendar,
      children: [
        SettingsSwitchRow(
          icon: AppIcons.holidays,
          color: _color,
          title: strings.settingsHolidays,
          setting: appHolidaysProvider,
        ),
        SettingsSwitchRow(
          icon: AppIcons.observances,
          color: _color,
          title: strings.settingsObservances,
          setting: appObservancesProvider,
          enabled: ref.watch(appHolidaysProvider),
        ),
        SettingsRow(
          icon: AppIcons.shifts,
          color: _color,
          title: strings.shiftSchedules,
          value: _schedules(ref),
          onTap: () => context.openPage('/settings/shifts'),
        ),
        if (ref.watch(reminderAccessProvider) != null)
          SettingsRow(
            icon: Icons.alarm_rounded,
            color: _color,
            title: strings.alarmSettings,
            onTap: () => context.openPage('/settings/reminders'),
          ),
        SettingsRow(
          icon: AppIcons.productionCalendar,
          color: _color,
          title: strings.productionCalendar,
          onTap: () => context.openPage('/calendar/preferences'),
        ),
      ],
    );
  }

  /// Один график назван по имени, несколько — числом.
  String? _schedules(WidgetRef ref) {
    final enabled = [
      for (final schedule in ref.watch(shiftSchedulesControllerProvider))
        if (schedule.isEnabled) schedule,
    ];
    return switch (enabled) {
      [] => null,
      [final only] =>
        '${only.organizationName} ${only.workDays}/${only.restDays}'.trim(),
      _ => '${enabled.length}',
    };
  }
}
