import '../memory/memory_item.dart';

/// Как идёт день или другой период: сколько сделано и что впереди.
class DayPlan {
  const DayPlan({
    required this.total,
    required this.done,
    this.next,
    this.afterNext,
  });

  /// Ближайшее — то, чьё время ещё не прошло. Дело без времени ждёт до конца
  /// своего дня, поэтому стоит после дел со временем, а просроченное — после
  /// всех.
  factory DayPlan.of(Iterable<MemoryItem> items, {required DateTime now}) {
    final all = [
      for (final item in items)
        if (!item.isArchived) item,
    ];
    final active = [
      for (final item in all)
        if (!item.isDone) item,
    ]..sort((left, right) => _due(left).compareTo(_due(right)));
    final minute = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    final ahead = [
      ...active.where((item) => !_due(item).isBefore(minute)),
      ...active.where((item) => _due(item).isBefore(minute)),
    ];
    final next = ahead.firstOrNull;
    final second = ahead.elementAtOrNull(1);
    return DayPlan(
      total: all.length,
      done: all.length - active.length,
      next: next,
      // Просроченное стоит в очереди последним, но следом за ближайшим не идёт:
      // «в 22:00, потом в 20:30» не бывает.
      afterNext: next == null || second == null
          ? null
          : _due(second).isBefore(_due(next))
              ? null
              : second,
    );
  }

  final int total;
  final int done;

  /// За что браться сейчас и что идёт следом.
  final MemoryItem? next;
  final MemoryItem? afterNext;

  int get left => total - done;

  /// Часть сделанного, от нуля до единицы.
  double get share => total == 0 ? 0 : done / total;

  static DateTime _due(MemoryItem item) {
    final date = item.memoryDate;
    return DateTime(
      date.year,
      date.month,
      date.day,
      0,
      item.timeMinutes ?? Duration.minutesPerDay - 1,
    );
  }
}
