import 'package:flutter_riverpod/flutter_riverpod.dart';

/// День, на который переехала линза календаря: его открывают или только что
/// закрыли. `null` — линза дома, на сегодняшнем дне.
///
/// Живёт дольше страницы календаря: на телефоне открытый день её заменяет, и
/// вернувшись, она кладёт линзу туда, откуда день раскрылся.
final calendarVisitedDayProvider =
    NotifierProvider<CalendarVisitedDay, DateTime?>(CalendarVisitedDay.new);

class CalendarVisitedDay extends Notifier<DateTime?> {
  @override
  DateTime? build() => null;

  void visit(DateTime day) => state = day;

  void goHome() => state = null;
}
