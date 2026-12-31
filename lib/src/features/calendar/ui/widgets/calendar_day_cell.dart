import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../state/production_calendar_provider.dart';
import '../../state/production_preferences.dart';

import 'calendar_cell_border_painter.dart';
import 'calendar_day_cell_body.dart';
import 'calendar_day_cell_surface.dart';
import 'calendar_day_press_effect.dart';

/// Ячейка дня в сетке месяца: её фон, рамка и содержимое.
class CalendarDayCell extends ConsumerWidget {
  const CalendarDayCell({
    super.key,
    required this.date,
    required this.locale,
    required this.isInVisibleMonth,
    required this.isToday,
    required this.items,
    required this.shiftSchedules,
    required this.holidays,
    required this.hasAlarm,
    this.hasShopping = false,
    required this.onTap,
  });

  final DateTime date;
  final String locale;
  final bool isInVisibleMonth;
  final bool isToday;
  final List<MemoryItem> items;
  final List<ShiftSchedule> shiftSchedules;
  final List<HolidayOccurrence> holidays;
  final bool hasAlarm;
  final bool hasShopping;
  final VoidCallback onTap;

  /// Скругление ячейки. Одно на все три места, где оно нужно: нажатие,
  /// заливка и рисованная рамка соседнего месяца.
  static const cornerRadius = 4.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day =
        ref.watch(productionCalendarProvider(date.year)).calendar.day(date);
    final highlight =
        ref.watch(productionPreferencesProvider.select((s) => s.highlight));
    final todayColor = calendarTodayColor(context);
    return _buildCell(context, day, highlight, todayColor);
  }

  Widget _buildCell(
    BuildContext context,
    ProductionDay? productionDay,
    bool highlight,
    Color todayColor,
  ) {
    final colors = Theme.of(context).colorScheme;
    final palette = AppSurfacePalette.of(context);
    final surface = CalendarDayCellSurface(
      dayOff: highlight && (productionDay?.isDayOff ?? false),
      shortened: highlight && productionDay == ProductionDay.shortened,
      isInVisibleMonth: isInVisibleMonth,
      hasItems: items.isNotEmpty,
      themeColors: AppThemeColors.of(context),
    );

    // Нажатие рисуется поверх плитки, а не под ней: `InkWell` снаружи
    // заливки отдаёт свою волну ближайшему материалу выше — материалу
    // `Scaffold`, — и проступает поверх страницы.
    final pressable = NotebookPressable(
      onTap: onTap,
      feel: PressFeel.day,
      pulse: false,
      borderRadius: BorderRadius.circular(cornerRadius),
      child: CalendarDayCellBody(
        productionDay: productionDay,
        date: date,
        locale: locale,
        isInVisibleMonth: isInVisibleMonth,
        isToday: isToday,
        items: items,
        shiftSchedules: shiftSchedules,
        holidays: holidays,
        hasAlarm: hasAlarm,
        hasShopping: hasShopping,
        foreground: surface.headerInk(colors, shiftSchedules),
        paperInk: surface.ink(colors),
        todayColor: todayColor,
        stamp: highlight && isInVisibleMonth && productionDay != null
            ? AppStrings.of(context).productionDayStamp(productionDay.name)
            : null,
      ),
    );
    return CalendarDayPressEffect(
      child: CustomPaint(
        foregroundPainter: surface.hasGradientBorder
            ? CalendarCellBorderPainter(
                borderStart: palette.borderStart,
                borderEnd: palette.borderEnd,
                cornerRadius: cornerRadius,
              )
            : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          // Обрезает праздничную ленту по скруглению ячейки: она лежит
          // вплотную к нижнему краю и без этого вылезла бы за углы.
          clipBehavior: Clip.antiAlias,
          decoration: surface.decoration(context, colors, palette),
          child: pressable,
        ),
      ),
    );
  }
}
