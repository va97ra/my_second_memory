import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../shared/ui/calendar_month_grid_data.dart';
import '../memory_copy_strings.dart';
import 'multi_date_cell.dart';

class MultiDateCalendar extends StatefulWidget {
  const MultiDateCalendar({
    super.key,
    required this.sourceDate,
    required this.selected,
    required this.onToggle,
  });

  final DateTime sourceDate;
  final Set<int> selected;
  final ValueChanged<int> onToggle;

  @override
  State<MultiDateCalendar> createState() => _MultiDateCalendarState();
}

class _MultiDateCalendarState extends State<MultiDateCalendar> {
  late DateTime _month =
      DateTime(widget.sourceDate.year, widget.sourceDate.month);

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final locale = strings.locale.languageCode;
    final theme = Theme.of(context).textTheme;
    final days = calendarDaysForMonth(_month);
    final height =
        MediaQuery.textScalerOf(context).scale(16).clamp(24.0, 40.0) + 24.0;
    return Column(
      children: [
        Text(
          strings.duplicateToDates,
          textAlign: TextAlign.center,
          style: theme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _arrow(-1, AppIcons.prev, strings.previousMonth),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  DateFormat.yMMMM(locale).format(_month),
                  textAlign: TextAlign.center,
                  style:
                      theme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            _arrow(1, AppIcons.next, strings.nextMonth),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              for (final label in calendarWeekdayLabels(locale))
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label, style: theme.labelMedium),
                    ),
                  ),
                ),
            ],
          ),
        ),
        for (var start = 0; start < days.length; start += 7)
          SizedBox(
            height: height,
            child: Row(children: [
              for (final day in days.skip(start).take(7))
                Expanded(child: _cell(day, strings)),
            ]),
          ),
      ],
    );
  }

  Widget _arrow(int offset, IconData icon, String tooltip) => IconButton(
        tooltip: tooltip,
        onPressed: () => setState(
            () => _month = DateTime(_month.year, _month.month + offset)),
        style: notebookIconButtonStyle(),
        icon: Icon(icon),
      );

  Widget _cell(DateTime day, AppStrings strings) {
    if (day.month != _month.month) return const SizedBox.shrink();
    final key = dateKey(day);
    return MultiDateCell(
      key: ValueKey(key),
      date: day,
      originalLabel: strings.originalDate,
      selected: widget.selected.contains(key),
      onTap:
          key == dateKey(widget.sourceDate) ? null : () => widget.onToggle(key),
    );
  }
}
