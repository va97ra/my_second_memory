import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/calendar/ui/widgets/calendar_day_cell_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Цвет дней и рамок, выбранный человеком: ложится на все дни своего месяца,
/// и число на нём читается.
void main() {
  const dark = AppThemeColors(Brightness.dark);
  const scheme = ColorScheme.dark();

  CalendarDayCellSurface surface(
    AppThemeColors colors, {
    bool visible = true,
    bool hasItems = false,
    bool dayOff = false,
  }) =>
      CalendarDayCellSurface(
        isInVisibleMonth: visible,
        hasItems: hasItems,
        themeColors: colors,
        dayOff: dayOff,
      );

  test('без выбора рамка есть только у дня с записями', () {
    expect(surface(dark).hasGradientBorder, isTrue);
    expect(surface(dark).borderColor(scheme).a, 0);
    expect(surface(dark, hasItems: true).borderColor(scheme), scheme.outline);
    expect(surface(dark).ink(scheme), scheme.onSurface);
  });

  test('своя рамка обводит все дни месяца одинаково', () {
    final gold = dark.withColor(AppColorRole.dayFrame, AppPalette.amber);
    for (final hasItems in [true, false]) {
      final day = surface(gold, hasItems: hasItems);
      expect(day.borderColor(scheme), AppPalette.amber);
      expect(day.hasGradientBorder, isFalse);
    }
    expect(surface(gold, visible: false).borderColor(scheme).a, 0);
  });

  test('на светлых днях тёмной темы число тёмное, а на шапке смены своё', () {
    final light = dark.withColor(AppColorRole.day, AppPalette.paperDay);
    final day = surface(light);
    expect(day.paper, AppPalette.paperDay);
    expect(contrastBetween(day.ink(scheme), day.paper), greaterThan(7));
    // Выходной остаётся своего цвета.
    expect(
      surface(light, dayOff: true).paper,
      dark[AppColorRole.weekend],
    );

    final shift = ShiftSchedule(
      id: 's1',
      organizationName: 'Завод',
      colorValue: 0xFF101040,
      startDate: DateTime(2026, 11),
      workDays: 2,
      restDays: 2,
    );
    expect(day.headerInk(scheme, [shift]), const Color(0xFFFFFFFF));
  });
}
