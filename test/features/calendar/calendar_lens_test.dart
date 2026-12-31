import 'dart:async';

import 'package:ez_design/ez_design.dart';
import 'package:ezhednevnik_v2/src/app/app.dart';
import 'package:ezhednevnik_v2/src/features/calendar/calendar.dart';
import 'package:ezhednevnik_v2/src/features/calendar/state/calendar_month_data.dart';
import 'package:ezhednevnik_v2/src/features/calendar/state/calendar_today_provider.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/state/memory_items_controller.dart';
import 'package:ezhednevnik_v2/src/features/security/state/security_provider.dart';
import 'package:ezhednevnik_v2/src/features/shift_schedules/state/shift_schedules_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../../support/widget_test_harness.dart';

/// Линза лежит на сегодняшнем дне и переезжает на тот, который открывают.
void main() {
  useTestEnvironment();

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, 15);
  final other = DateTime(now.year, now.month, 24);

  Finder cell(DateTime day) =>
      find.byKey(ValueKey('calendar_day_${calendarDateStringKey(day)}'));
  LensSpot? lens(WidgetTester tester) =>
      tester.widget<MagnifyingLens>(find.byType(MagnifyingLens)).spot;
  final dayPage = find.byType(CalendarDayPages);

  Future<void> open(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(testProviderScope(
      overrides: [
        securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
        memoryRepositoryProvider.overrideWithValue(EmptyMemoryRepository()),
        shiftScheduleRepositoryProvider
            .overrideWithValue(FakeShiftScheduleRepository()),
        calendarTodayProvider.overrideWithValue(today),
      ],
      child: const EzhednevnikV2App(),
    ));
    await tester.pumpAndSettle();
    await openTab(tester, 'calendar');
    await tester.pumpAndSettle();
  }

  testWidgets('дома линза на сегодняшнем дне и открывает его сразу',
      (tester) async {
    await open(tester);
    final grid =
        tester.getTopLeft(find.byKey(const ValueKey('calendar_month_grid')));
    final glass = lens(tester)!.glass.shift(grid);
    expect(lens(tester)!.over, today);
    expect(glass, rectMoreOrLessEquals(tester.getRect(cell(today))),
        reason: 'стекло не заходит на соседние дни');

    await tester.tap(cell(today));
    await tester.pump();
    await tester.pump();
    expect(dayPage, findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('к другому дню линза сперва доезжает, потом он открывается',
      (tester) async {
    await open(tester);
    await tester.tap(cell(other));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(lens(tester)!.over, other);
    expect(dayPage, findsNothing);

    await tester.pumpAndSettle();
    expect(dayPage, findsOneWidget);

    unawaited(tester.binding.handlePopRoute());
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    // День ещё сворачивается: линза ждёт его там, откуда он раскрылся.
    expect(lens(tester)!.over, other);
    await tester.pumpAndSettle();
    expect(dayPage, findsNothing);
    expect(lens(tester)!.over, today);
  });

  testWidgets('в другом месяце линза появляется на нажатом дне, а месяц цел',
      (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('calendar_next_month')));
    await tester.pumpAndSettle();
    expect(lens(tester), isNull);

    final day = DateTime(now.year, now.month + 1, 10);
    await tester.tap(cell(day));
    await tester.pumpAndSettle();
    expect(dayPage, findsOneWidget);
    unawaited(tester.binding.handlePopRoute());
    await tester.pumpAndSettle();
    final month = DateFormat('LLLL', 'ru').format(day);
    expect(
      find.text('${month[0].toUpperCase()}${month.substring(1)} ${day.year}'),
      findsOneWidget,
    );
    expect(lens(tester), isNull);
  });

  testWidgets('ушли в другой раздел посреди пути — день не открывается',
      (tester) async {
    await open(tester);
    await tester.tap(cell(other));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await openTab(tester, 'notes');
    await tester.pumpAndSettle();
    expect(dayPage, findsNothing);
    await openTab(tester, 'calendar');
    await tester.pumpAndSettle();
    expect(dayPage, findsNothing);
    expect(lens(tester)!.over, today);
  });

  testWidgets('с выключенными анимациями день открывается без пути',
      (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await open(tester);
    await tester.tap(cell(other));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
    expect(dayPage, findsOneWidget);
    await tester.pumpAndSettle();
  });
}
