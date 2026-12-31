/// День, которым открывается новая операция, пока в финансах виден месяц
/// [month]: ближайший к сегодняшнему из дней этого месяца.
///
/// В текущем месяце это сегодня, в прошлом — его последний день, в будущем —
/// первый. Иначе операция, начатая в открытом прошлом месяце, молча легла бы
/// в текущий и пропала с экрана.
DateTime defaultFinanceEntryDate({
  required DateTime month,
  required DateTime now,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final first = DateTime(month.year, month.month);
  final last = DateTime(month.year, month.month + 1, 0);
  if (today.isBefore(first)) return first;
  if (today.isAfter(last)) return last;
  return today;
}
