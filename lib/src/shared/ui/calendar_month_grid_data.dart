/// Дни полных недель с понедельника, включая края соседних месяцев.
List<DateTime> calendarDaysForMonth(DateTime month) {
  final firstDay = DateTime(month.year, month.month);
  final leadingDays = firstDay.weekday - DateTime.monday;
  final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
  final cellCount = ((leadingDays + daysInMonth + 6) ~/ 7) * 7;
  return [
    for (var index = 0; index < cellCount; index++)
      DateTime(month.year, month.month, 1 - leadingDays + index),
  ];
}

List<String> calendarWeekdayLabels(String locale) => locale == 'ru'
    ? const ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс']
    : const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
