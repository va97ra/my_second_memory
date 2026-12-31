import '../memory/memory_item.dart';
import '../shopping/shopping_list.dart';

/// Соседняя календарная дата. В день перевода часов сутки могут не быть 24 ч.
DateTime calendarDayOffset(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

/// Отсчёт от полуночи дня начала. Сутки — верхняя граница длительности.
/// Ровно 00:00 закрывает предыдущий день, на следующем уже нет отрезка.
abstract final class CalendarInterval {
  static const day = Duration.minutesPerDay;

  static int? endFromClock(int start, int? end) => end == null || end == start
      ? null
      : end < start
          ? day + end
          : end;

  static bool continues(int? start, int? end) =>
      start != null && start >= 0 && start < day && end != null && end > day;
}

extension CalendarRecordInterval on MemoryItem {
  bool get continuesNextDay =>
      CalendarInterval.continues(timeMinutes, endMinutes);
}

extension CalendarShoppingInterval on ShoppingList {
  bool get continuesNextDay =>
      CalendarInterval.continues(startMinutes, endMinutes);
}
