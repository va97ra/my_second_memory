import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import '../../state/calendar_month_data.dart';
import 'calendar_day_slot.dart';
import 'calendar_lens.dart';

/// Сетка месяца: семь столбцов и столько строк, сколько занял месяц.
///
/// Ячейки не прокручиваются: месяц целиком помещается в отведённую высоту, а
/// её делят поровну между строками.
class CalendarMonthGrid extends StatelessWidget {
  const CalendarMonthGrid({
    super.key,
    required this.locale,
    required this.visibleMonth,
    required this.onSelectDate,
  });

  final String locale;
  final DateTime visibleMonth;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final days = calendarDaysForMonth(visibleMonth);

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = calendarGridSpacing;
        final rowCount = days.length ~/ 7;
        final cell = Size(
          (constraints.maxWidth - spacing * 6) / 7,
          (constraints.maxHeight - spacing * (rowCount - 1)) / rowCount,
        );

        return SizedBox.expand(
          key: const ValueKey('calendar_month_grid'),
          child: CalendarLens(
            days: days,
            visibleMonth: visibleMonth,
            placeOf: (index) =>
                Offset(
                  (index % 7) * (cell.width + spacing),
                  (index ~/ 7) * (cell.height + spacing),
                ) &
                cell,
            onSelectDate: onSelectDate,
            builder: (onTapDay) => GridView.builder(
              padding: EdgeInsets.zero,
              primary: false,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: spacing,
                crossAxisSpacing: spacing,
                childAspectRatio: cell.aspectRatio,
              ),
              // Свой слой у каждой ячейки есть: `LensTile`.
              addRepaintBoundaries: false,
              itemCount: days.length,
              itemBuilder: (context, index) => _cell(days[index], onTapDay),
            ),
          ),
        );
      },
    );
  }

  Widget _cell(DateTime day, ValueChanged<DateTime> onTap) {
    return CalendarDaySlot(
      key: ValueKey('calendar_day_${calendarDateStringKey(day)}'),
      day: day,
      locale: locale,
      visibleMonth: visibleMonth,
      onTap: () => onTap(day),
    );
  }
}
