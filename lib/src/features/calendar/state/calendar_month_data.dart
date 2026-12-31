import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ez_domain/ez_domain.dart';
import 'calendar_preferences_controller.dart';
import '../../memory_items/memory_items.dart';
import '../../shopping/shopping.dart';
import '../../shift_schedules/shift_schedules.dart';
import 'holiday_providers.dart';
import '../../../shared/ui/calendar_month_grid_data.dart';

export '../../../shared/ui/calendar_month_grid_data.dart';

/// Что нужно одной ячейке дня. Равенство сравнивает содержимое: ячейка
/// подписана на него и не перерисовывается, если её день не изменился.
@immutable
class CalendarDayCellData {
  const CalendarDayCellData({
    this.items = const [],
    this.shifts = const [],
    this.holidays = const [],
    this.hasAlarm = false,
    this.hasShopping = false,
  });

  final List<MemoryItem> items;
  final List<ShiftSchedule> shifts;
  final List<HolidayOccurrence> holidays;
  final bool hasAlarm;
  final bool hasShopping;

  @override
  bool operator ==(Object other) =>
      other is CalendarDayCellData &&
      other.hasAlarm == hasAlarm &&
      other.hasShopping == hasShopping &&
      listEquals(other.items, items) &&
      listEquals(other.shifts, shifts) &&
      listEquals(
        [for (final holiday in other.holidays) holiday.id],
        [for (final holiday in holidays) holiday.id],
      );

  @override
  int get hashCode => Object.hash(
        hasAlarm,
        hasShopping,
        Object.hashAll(items),
        Object.hashAll(shifts),
        holidays.length,
      );
}

class CalendarMonthData {
  const CalendarMonthData({
    required this.days,
    required this.itemsByDay,
    required this.shiftsByDay,
    required this.shiftSchedules,
    required this.holidaysByDay,
    required this.alarmDays,
    this.shoppingDays = const {},
  });

  factory CalendarMonthData.build({
    required DateTime month,
    required List<MemoryItem> items,
    List<MemoryItem> allItems = const [],
    Set<int> persistedAlarmDays = const {},
    Set<int> shoppingDays = const {},
    required List<ShiftSchedule> shiftSchedules,
    HolidayCalendarService? holidayService,
    bool showHolidays = true,
  }) {
    final resolvedHolidayService = holidayService ?? HolidayCalendarService();
    final days = calendarDaysForMonth(month);
    final itemsByDay = <int, List<MemoryItem>>{};
    for (final item in items) {
      itemsByDay.putIfAbsent(dateKey(item.memoryDate), () => []).add(item);
      if (item.continuesNextDay) {
        final next = calendarDayOffset(item.memoryDate, 1);
        (itemsByDay[dateKey(next)] ??= []).add(item);
      }
    }
    final shiftsByDay = <int, List<ShiftSchedule>>{};
    for (final day in days) {
      final matches = [
        for (final schedule in shiftSchedules)
          if (schedule.isWorkday(day)) schedule,
      ];
      if (matches.isNotEmpty) shiftsByDay[dateKey(day)] = matches;
    }
    final holidaysByDay = <int, List<HolidayOccurrence>>{};
    if (showHolidays) {
      for (final holiday
          in resolvedHolidayService.holidaysForRange(days.first, days.last)) {
        holidaysByDay.putIfAbsent(dateKey(holiday.date), () => []).add(holiday);
      }
    }
    final alarmDays = <int>{...persistedAlarmDays};
    final reminderItems = persistedAlarmDays.isEmpty
        ? <String, MemoryItem>{
            for (final item in allItems) item.id: item,
            for (final item in items) item.id: item,
          }.values
        : items;
    for (final item in reminderItems) {
      if (item.hasActiveReminder) {
        alarmDays.add(dateKey(item.remindAt!));
      }
    }
    for (final schedule in shiftSchedules) {
      if (!schedule.isEnabled) continue;
      for (var slot = 0; slot < schedule.alarms.length; slot++) {
        final alarm = schedule.alarms[slot];
        if (!alarm.isEnabled) continue;
        for (final day in days) {
          if (shiftAlarmOnDay(schedule, alarm, slot, day)) {
            alarmDays.add(dateKey(day));
          }
        }
      }
    }
    return CalendarMonthData(
      days: days,
      itemsByDay: itemsByDay,
      shiftsByDay: shiftsByDay,
      shiftSchedules: shiftSchedules,
      holidaysByDay: holidaysByDay,
      alarmDays: alarmDays,
      shoppingDays: shoppingDays,
    );
  }

  /// Данные одной ячейки.
  CalendarDayCellData cellFor(DateTime day) {
    final key = dateKey(day);
    return CalendarDayCellData(
      items: itemsByDay[key] ?? const [],
      shifts: shiftsByDay[key] ?? const [],
      holidays: holidaysByDay[key] ?? const [],
      hasAlarm: alarmDays.contains(key),
      hasShopping: shoppingDays.contains(key),
    );
  }

  final List<DateTime> days;
  final Map<int, List<MemoryItem>> itemsByDay;
  final Map<int, List<ShiftSchedule>> shiftsByDay;
  final List<ShiftSchedule> shiftSchedules;
  final Map<int, List<HolidayOccurrence>> holidaysByDay;
  final Set<int> alarmDays;
  final Set<int> shoppingDays;
}

final calendarMonthDataProvider =
    Provider.family<CalendarMonthData, DateTime>((ref, month) {
  final memoryIndex = ref.watch(memoryItemsIndexProvider);
  return CalendarMonthData.build(
    month: month,
    items: ref.watch(visibleCalendarItemsProvider(month)),
    persistedAlarmDays: memoryIndex.activeReminderDays,
    shoppingDays: ref.watch(shoppingDaysProvider).dates,
    shiftSchedules: ref.watch(shiftSchedulesControllerProvider),
    holidayService: ref.watch(holidayCalendarServiceProvider),
    showHolidays: ref.watch(appHolidaysProvider),
  );
});

String calendarDateStringKey(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}
