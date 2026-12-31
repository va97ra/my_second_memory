import 'shift_presets.dart';
import 'shift_schedule.dart';

/// И календарь, и планировщик смотрят на день звонка, а не начала смены.
/// У второго сигнала суточной смены рабочим должен быть вчерашний день.
bool shiftAlarmOnDay(
  ShiftSchedule schedule,
  ShiftAlarm alarm,
  int slot,
  DateTime day,
) {
  if (!schedule.isEnabled ||
      !alarm.isEnabled ||
      alarm.timeMinutes < 0 ||
      alarm.timeMinutes >= Duration.minutesPerDay) {
    return false;
  }
  if (slot == 0) return schedule.isWorkday(day);
  return slot == 1 &&
      schedule.supportsNextDayAlarm &&
      schedule.isWorkday(DateTime.utc(day.year, day.month, day.day - 1));
}

List<DateTime> shiftAlarmTimes(
  ShiftSchedule schedule,
  ShiftAlarm alarm,
  int slot, {
  required DateTime now,
  int horizonDays = shiftAlarmHorizonDays,
}) {
  if (!schedule.isEnabled || !alarm.isEnabled) return const [];
  final times = <DateTime>[];
  for (var offset = 0; offset <= horizonDays; offset++) {
    // Сутки с переводом часов могут длиться 23 или 25 часов.
    final day = DateTime.utc(now.year, now.month, now.day + offset);
    if (!shiftAlarmOnDay(schedule, alarm, slot, day)) continue;
    final at = DateTime(
      day.year,
      day.month,
      day.day,
      alarm.timeMinutes ~/ Duration.minutesPerHour,
      alarm.timeMinutes % Duration.minutesPerHour,
    );
    if (at.isAfter(now)) times.add(at);
  }
  return times;
}
