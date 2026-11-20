import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:intl/intl.dart';

/// День закупки словами: «Сегодня», «Завтра» или «Вс, 22 ноября».
String shoppingDayText(
  AppStrings strings,
  String locale,
  DateTime day, {
  required DateTime today,
}) {
  final date = DateTime(day.year, day.month, day.day);
  final now = DateTime(today.year, today.month, today.day);
  if (date == now) return strings.today;
  if (date == DateTime(now.year, now.month, now.day + 1)) {
    return strings.shoppingTomorrow;
  }
  return toBeginningOfSentenceCase(
      DateFormat('EE, d MMMM', locale).format(date));
}

/// Примерное время закупки: «9:00–11:00» или «9:00»; `null` — без времени.
String? shoppingTimeText(ShoppingList list) {
  final start = list.startMinutes;
  if (start == null) return null;
  final end = list.endMinutes;
  return end == null
      ? formatMinutesOfDay(start)
      : '${formatMinutesOfDay(start)}–${formatMinutesOfDay(end)}';
}

/// Когда закупка — днём и временем, одной строкой.
String shoppingPlanText(
  AppStrings strings,
  String locale,
  ShoppingList list, {
  required DateTime today,
}) {
  final day = list.plannedOn;
  if (day == null) return strings.shoppingNoDate;
  final dayText = shoppingDayText(strings, locale, day, today: today);
  final time = shoppingTimeText(list);
  return time == null ? dayText : '$dayText, $time';
}

/// Название на карточке: данное человеком или «Покупки».
String shoppingTitle(AppStrings strings, ShoppingList list) =>
    list.title.isEmpty ? strings.shopping : list.title;
