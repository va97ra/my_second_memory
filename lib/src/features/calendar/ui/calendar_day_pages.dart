import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import 'calendar_day_screen.dart';
import 'widgets/day_timeline.dart';

/// Дни календаря: открывается нажатый, соседние листаются пальцем.
class CalendarDayPages extends StatefulWidget {
  const CalendarDayPages({required this.date, super.key});

  final DateTime date;

  @override
  State<CalendarDayPages> createState() => _CalendarDayPagesState();
}

class _CalendarDayPagesState extends State<CalendarDayPages> {
  late DateTime _date = widget.date;
  DayTimelineFocus? _focus;

  @override
  void didUpdateWidget(CalendarDayPages oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.date != widget.date) {
      _date = widget.date;
      _focus = null;
    }
  }

  void _step(int days, [DayTimelineFocus? focus]) => setState(() {
        _date = DateTime(_date.year, _date.month, _date.day + days);
        _focus = focus;
      });

  @override
  Widget build(BuildContext context) => PageLeaves(
        swipeKey: const ValueKey('calendar_day_swipe_area'),
        onStep: _step,
        // У каждого дня своя прокрутка: шкала сама встаёт на его первое дело.
        child: CalendarDayScreen(
            key: ValueKey(_date),
            date: _date,
            focus: _focus,
            onNext: (focus) => _step(1, focus)),
      );
}
