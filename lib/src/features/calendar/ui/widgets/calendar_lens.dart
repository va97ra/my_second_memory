import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/calendar_today_provider.dart';
import '../../state/calendar_visited_day.dart';

/// Линза над сеткой месяца. Дома она лежит на сегодняшнем дне. Нажали другой —
/// переезжает к нему, и день раскрывается уже из-под стекла.
class CalendarLens extends ConsumerStatefulWidget {
  const CalendarLens({
    super.key,
    required this.days,
    required this.visibleMonth,
    required this.placeOf,
    required this.onSelectDate,
    required this.builder,
  });

  /// Дни страницы по порядку клеток.
  final List<DateTime> days;
  final DateTime visibleMonth;

  /// Место клетки по её номеру.
  final Rect Function(int index) placeOf;
  final ValueChanged<DateTime> onSelectDate;

  /// Сетка. Нажатый день она отдаёт линзе.
  final Widget Function(ValueChanged<DateTime> onTapDay) builder;

  @override
  ConsumerState<CalendarLens> createState() => _CalendarLensState();
}

class _CalendarLensState extends ConsumerState<CalendarLens> {
  /// День, к которому линза едет, чтобы его открыть.
  DateTime? _awaited;

  /// Сетка одна на весь путь: линза едет над ней, а не собирает её заново.
  late Widget _grid = widget.builder(_open);

  /// Клетка под линзой или `-1`, если на этой странице её нет.
  int _indexOver(DateTime today, DateTime? visited) {
    if (visited != null) {
      final index = widget.days.indexWhere((day) => isSameDay(day, visited));
      if (index >= 0) return index;
    }
    // Сегодня в хвосте соседнего месяца — просто бледное число.
    return today.month == widget.visibleMonth.month
        ? widget.days.indexWhere((day) => isSameDay(day, today))
        : -1;
  }

  void _open(DateTime day) {
    if (_awaited == day) return;
    final index = _indexOver(
      ref.read(calendarTodayProvider),
      ref.read(calendarVisitedDayProvider),
    );
    if (_awaited == null && index >= 0 && widget.days[index] == day) {
      widget.onSelectDate(day);
      return;
    }
    _awaited = day;
    ref.read(calendarVisitedDayProvider.notifier).visit(day);
  }

  void _arrived(Object over) {
    if (over != _awaited) return;
    _awaited = null;
    widget.onSelectDate(over as DateTime);
  }

  @override
  void didUpdateWidget(CalendarLens oldWidget) {
    super.didUpdateWidget(oldWidget);
    _grid = widget.builder(_open);
    // Месяц перелистнули, не дождавшись линзы: открывать уже нечего.
    if (oldWidget.visibleMonth != widget.visibleMonth) _forget();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Ушли в другой раздел посреди пути.
    if (!TickerMode.valuesOf(context).enabled) _forget();
  }

  void _forget() {
    if (_awaited == null) return;
    _awaited = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(calendarVisitedDayProvider.notifier).goHome();
    });
  }

  @override
  Widget build(BuildContext context) {
    final index = _indexOver(
      ref.watch(calendarTodayProvider),
      ref.watch(calendarVisitedDayProvider),
    );
    return MagnifyingLens(
      spot: index < 0
          ? null
          : (
              over: widget.days[index],
              glass: widget.placeOf(index),
            ),
      // В этом углу клетки стоит число.
      focus: Alignment.topLeft,
      onArrive: _arrived,
      child: _grid,
    );
  }
}
