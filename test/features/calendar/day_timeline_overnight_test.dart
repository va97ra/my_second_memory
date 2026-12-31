import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/app/app.dart';
import 'package:ezhednevnik_v2/src/features/calendar/state/calendar_month_data.dart';
import 'package:ezhednevnik_v2/src/features/calendar/state/calendar_year_data.dart';
import 'package:ezhednevnik_v2/src/features/calendar/ui/widgets/calendar_day_cell.dart';
import 'package:ezhednevnik_v2/src/features/calendar/ui/widgets/day_timeline.dart';
import 'package:ezhednevnik_v2/src/features/calendar/ui/widgets/day_timeline_card.dart';
import 'package:ezhednevnik_v2/src/features/calendar/ui/widgets/day_timeline_geometry.dart';
import 'package:ezhednevnik_v2/src/features/calendar/ui/widgets/day_timeline_handle.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/memory_items.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();

  testWidgets(
      'Ночная смена 23:00–02:00, прокрутка флажком и одна запись на две даты',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = EmptyMemoryRepository();
    final day = DateTime(2026, 12, 31);
    final next = DateTime(2027);
    await tester.pumpWidget(testProviderScope(overrides: [
      securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
      memoryRepositoryProvider.overrideWithValue(repository),
    ], child: const EzhednevnikV2App()));
    await tester.pumpAndSettle();
    await openTab(tester, 'calendar');
    final router =
        GoRouter.of(tester.element(find.byType(CalendarDayCell).first));
    router.go('/calendar/day?date=2026-12-31');
    await tester.pumpAndSettle();

    final timeline = find.byType(DayTimeline);
    final scale = tester
        .state<ScrollableState>(
          find
              .descendant(of: timeline, matching: find.byType(Scrollable))
              .first,
        )
        .position;
    final area = tester.getRect(timeline);
    scale.jumpTo(dayTimelineDayHeight - area.height + 120);
    await tester.pumpAndSettle();
    await tester.tapAt(
        Offset(area.center.dx, area.bottom - 120 - dayTimelineHourHeight + 1));
    await tester.pumpAndSettle();
    expect(find.text('23:00 – 00:00'), findsOneWidget);
    final handles = find.byType(DayTimelineHandle);
    final grab = tester.getCenter(handles.last);
    final before = scale.pixels;
    final finger = await tester.startGesture(grab);
    await tester.pump(const Duration(milliseconds: 600));
    final edge = Offset(grab.dx, area.bottom - 3);
    await finger.moveTo(edge);
    await tester.pump();
    final paused = scale.pixels;
    // Неподвижный палец, без дополнительных move. Проезжаем через границу года.
    for (var i = 0; i < 48; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(scale.pixels, greaterThan(paused + 90));
    expect(repository.savedItems, isEmpty);
    await finger.moveTo(grab.translate(
        0,
        dayTimelineDividerHeight +
            2 * dayTimelineHourHeight -
            (scale.pixels - before)));
    await tester.pump();
    await finger.up();
    await tester.pumpAndSettle();
    expect(find.text('23:00 – 02:00 (+1)'), findsOneWidget);
    final stopped = scale.pixels;
    await tester.pump(const Duration(milliseconds: 200));
    expect(scale.pixels, stopped);
    await tester.tap(find.byType(DayTimelineCard).last);
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const ValueKey('record_editor_text')), 'Ночная смена');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    final saved = repository.savedItems.single;
    expect(saved.memoryDate, day);
    expect((saved.timeMinutes, saved.endMinutes), (1380, 1560));
    expect(MemoryItem.fromJson(saved.toJson()).endMinutes, 1560);
    expect(find.textContaining('23:00–00:00'), findsOneWidget);
    expect(find.textContaining('00:00–02:00'), findsOneWidget);
    final container = ProviderScope.containerOf(tester.element(timeline));
    expect(container.read(memoryItemsForDayProvider(next)), isEmpty);
    expect(
        container
            .read(calendarMonthDataProvider(next))
            .cellFor(next)
            .items
            .single
            .id,
        saved.id);
    expect(
        container
            .read(calendarYearDataProvider(2027))
            .first
            .cellFor(next)
            .items
            .single
            .id,
        saved.id);

    await tester.tap(find.byKey(const ValueKey('timeline_next_day')));
    await tester.pumpAndSettle();
    expect(tester.widget<DayTimeline>(timeline).date, next);
    expect(find.textContaining('23:00–00:00'), findsNothing);
    expect(find.textContaining('00:00–02:00'), findsOneWidget);
    await tester.tap(find.byType(DayTimelineCard));
    await tester.pumpAndSettle();
    expect(handles, findsOneWidget);
    final resize = await tester.startGesture(tester.getCenter(handles));
    await tester.pump(const Duration(milliseconds: 600));
    await resize.moveBy(const Offset(0, -dayTimelineHourHeight));
    await tester.pump();
    expect(repository.savedItems.single.endMinutes, 1560);
    await resize.up();
    await tester.pumpAndSettle();
    final edited = repository.savedItems.single;
    expect(
        (edited.id, edited.memoryDate, edited.timeMinutes, edited.endMinutes),
        (saved.id, day, 1380, 1500));
    expect(tester.takeException(), isNull);
  });
}
