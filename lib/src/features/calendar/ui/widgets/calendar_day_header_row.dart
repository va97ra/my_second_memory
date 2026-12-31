import 'package:ez_domain/ez_domain.dart';
import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import 'day_number.dart';

/// Верх ячейки дня. Числу и меткам оставляем место даже на узком экране.
class CalendarDayHeaderRow extends StatelessWidget {
  const CalendarDayHeaderRow({
    super.key,
    required this.day,
    required this.foreground,
    required this.isInVisibleMonth,
    required this.isToday,
    required this.hasAlarm,
    required this.hasShopping,
    required this.todayColor,
    this.productionDay,
  });

  final int day;
  final ProductionDay? productionDay;
  final Color foreground;
  final bool isInVisibleMonth;
  final bool isToday;
  final bool hasAlarm;
  final bool hasShopping;

  /// Цвет кружка под сегодняшним числом.
  final Color todayColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: DayNumber(
                day: day,
                isDayOff: productionDay?.isDayOff ?? false,
                isShortened: productionDay == ProductionDay.shortened,
                statusLabel: productionDay == null
                    ? null
                    : AppStrings.of(context)
                        .productionDayLabel(productionDay!.name),
                isToday: isToday,
                color: foreground,
                todayColor: todayColor,
              ),
            ),
          ),
          if ((hasShopping && isInVisibleMonth) || hasAlarm)
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 1.5,
                  children: [
                    if (hasShopping && isInVisibleMonth)
                      Semantics(
                        key: const ValueKey('calendar_shopping'),
                        label: AppStrings.of(context).shopping,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppPalette.success,
                            border: Border.all(color: Colors.white, width: 1),
                          ),
                        ),
                      ),
                    if (hasAlarm)
                      Icon(Icons.alarm_rounded, size: 12.5, color: foreground),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
