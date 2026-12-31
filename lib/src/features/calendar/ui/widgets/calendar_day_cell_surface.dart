import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/shift_schedule_color.dart';
import 'calendar_day_cell.dart';

/// Цвет отметки сегодняшнего дня: кружок под числом.
Color calendarTodayColor(BuildContext context) =>
    AppThemeColors.of(context)[AppColorRole.today];

/// Бумага ячейки дня: заливка, рамка и тень.
///
/// Одно место, где решается, чем день отличается от соседей. Сегодняшний
/// отличает не бумага, а линза над ней: её кладёт `CalendarLens`.
@immutable
class CalendarDayCellSurface {
  const CalendarDayCellSurface({
    required this.isInVisibleMonth,
    required this.hasItems,
    required this.themeColors,
    this.dayOff = false,
    this.shortened = false,
  });

  final bool isInVisibleMonth;
  final bool hasItems;

  /// Цвета темы страницы: ими отмечены выходной и сокращённый день.
  final AppThemeColors themeColors;
  final bool dayOff;
  final bool shortened;

  BoxDecoration decoration(
    BuildContext context,
    ColorScheme colors,
    AppSurfacePalette palette,
  ) {
    return BoxDecoration(
      gradient: isInVisibleMonth ? palette.surfaceGradient(base: paper) : null,
      borderRadius: BorderRadius.circular(CalendarDayCell.cornerRadius),
      border: Border.all(
        color: borderColor(colors),
        // Выбранная рамка чуть толще: ради неё её и выбирали.
        width: _ownFrame ? 1.5 : 1,
      ),
      boxShadow: _shadow(context, colors),
    );
  }

  /// Выбрал ли человек рамку сам. Своя обводит все дни одинаково.
  bool get _ownFrame => themeColors.isChanged(AppColorRole.dayFrame);

  /// Пустую плитку обводит тонкий перелив, а не ровная линия.
  bool get hasGradientBorder => isInVisibleMonth && !hasItems && !_ownFrame;

  Color borderColor(ColorScheme colors) {
    if (!isInVisibleMonth) return Colors.transparent;
    if (_ownFrame) return themeColors[AppColorRole.dayFrame];
    return hasItems ? colors.outline : Colors.transparent;
  }

  /// Чернила на бумаге дня. Её цвет выбирает человек, поэтому на своей бумаге
  /// они берутся по её светлоте, а на исходной — у темы.
  Color ink(ColorScheme colors) {
    if (!isInVisibleMonth) return colors.onSurface.withValues(alpha: 0.38);
    final own = themeColors.isChanged(AppColorRole.day);
    return dayOff || shortened || own
        ? readableInkOn(_paper)
        : colors.onSurface;
  }

  /// Чернила числа и значков — одни для большой ячейки и для миниатюры года.
  /// В дне со сменой число стоит на шапке графика, и читаться должно на ней.
  Color headerInk(ColorScheme colors, List<ShiftSchedule> shifts) =>
      isInVisibleMonth && shifts.isNotEmpty
          ? readableInkOn(shiftScheduleColor(themeColors, shifts.first))
          : ink(colors);

  List<BoxShadow>? _shadow(BuildContext context, ColorScheme colors) {
    if (NotebookVisuals.maybeOf(context) == null) return null;
    // У дня чужого месяца бумаги нет — плитка прозрачная, и тень под ней
    // просвечивала серой заливкой: в тёмной теме такой день выходил светлее
    // дней своего месяца.
    if (!isInVisibleMonth) return null;
    return notebookSurfaceShadow(context, NotebookSurfaceDepth.tile);
  }

  /// Заливка одна и та же и для дня с записями, и для дня без них: записи
  /// показывает рамка, смену — полоса сверху, а бумага
  /// говорит только о том, рабочий ли это день.
  Color get paper => isInVisibleMonth ? _paper : Colors.transparent;

  Color get _paper =>
      productionDaySurface(themeColors, dayOff: dayOff, shortened: shortened);
}
