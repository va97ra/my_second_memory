import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/calendar/ui/widgets/day_timeline.dart';
import 'package:ezhednevnik_v2/src/features/calendar/ui/widgets/day_timeline_geometry.dart';
import 'package:ezhednevnik_v2/src/features/calendar/ui/widgets/day_timeline_handle.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/state/memory_items_controller.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();
  Future<void> click(WidgetTester tester, Offset position) async {
    final gesture =
        await tester.startGesture(position, kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(milliseconds: 48));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  Future<TestGesture> drag(
      WidgetTester tester, Offset start, double distance) async {
    final gesture =
        await tester.startGesture(start, kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(milliseconds: 32));
    for (var i = 1; i <= 4; i++) {
      await gesture.moveTo(start + Offset(0, distance * i / 4));
      await tester.pump(const Duration(milliseconds: 16));
    }
    return gesture;
  }

  testWidgets(
      'клик и короткое перетаскивание флажка меняют весь интервал черновика',
      (tester) async {
    (int, int)? created;
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
      theme: buildNotebookTheme(),
      home: Scaffold(
          body: DayTimeline(
              items: const [], onCreate: (a, b) => created = (a, b))),
    )));
    await tester.pumpAndSettle();
    await click(tester, const Offset(150, 130));
    expect(find.text('09:00 – 10:00'), findsOneWidget);
    final flag = find.byType(DayTimelineHandle).last;
    final gesture = await drag(tester, tester.getCenter(flag), 32);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('09:00 – 10:30'), findsOneWidget);
    await click(tester, const Offset(150, 155));
    expect(created, (540, 630));
    expect(tester.takeException(), isNull);
  });

  Future<EmptyMemoryRepository> openEntry(WidgetTester tester) async {
    final date = DateTime(2026, 12, 20);
    final repository = EmptyMemoryRepository()
      ..savedItems = [
        MemoryItem(
            id: 'record',
            title: 'Встреча',
            type: MemoryType.task,
            memoryDate: date,
            createdAt: date,
            updatedAt: date,
            timeMinutes: 540,
            endMinutes: 600),
      ];
    await tester.pumpWidget(testProviderScope(
      overrides: [memoryRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
          theme: buildNotebookTheme(),
          home: Scaffold(
              body: Consumer(
            builder: (context, ref, _) => DayTimeline(
                items: ref.watch(memoryItemsControllerProvider),
                onCreate: (_, __) {}),
          ))),
    ));
    await tester.pumpAndSettle();

    return repository;
  }

  testWidgets('отмена жеста на флажке возвращает исходную рамку',
      (tester) async {
    final repository = await openEntry(tester);
    await click(tester, tester.getCenter(find.text('Встреча')));
    final bottom = find.byType(DayTimelineHandle).last;
    final start = tester.getCenter(bottom);
    final gesture = await drag(tester, start, 32);
    expect(tester.getCenter(bottom).dy, greaterThan(start.dy));
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(tester.getCenter(bottom), start);
    expect(repository.savedItems.single.endMinutes, 600);
  });

  for (final handle in [false, true]) {
    testWidgets('отмена после удержания возвращает время, флажок = $handle',
        (tester) async {
      final repository = await openEntry(tester);
      final card = find.text('Встреча');
      if (handle) {
        await tester.tap(card);
        await tester.pumpAndSettle();
      }
      final target = handle ? find.byType(DayTimelineHandle).last : card;
      final start = tester.getCenter(target);
      final touch = await tester.startGesture(start);
      await tester.pump(const Duration(milliseconds: 550));
      await touch.moveTo(start + const Offset(0, 32));
      await tester.pump();
      expect(tester.getCenter(target).dy, greaterThan(start.dy));
      await touch.cancel();
      await tester.pumpAndSettle();
      expect(tester.getCenter(target), start);
      expect(repository.savedItems.single.timeMinutes, 540);
      expect(repository.savedItems.single.endMinutes, 600);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('движение пальца без удержания листает шкалу', (tester) async {
    final repository = await openEntry(tester);
    final entry = find.text('Встреча');
    final y = tester.getCenter(entry).dy;
    final scroll = await tester.startGesture(tester.getCenter(entry));
    await scroll.moveBy(const Offset(0, -25));
    await tester.pump();
    await scroll.moveBy(const Offset(0, -38));
    await tester.pump();
    expect(tester.getCenter(entry).dy, lessThan(y));
    await scroll.up();
    await tester.pumpAndSettle();
    expect(find.byType(DayTimelineHandle), findsNothing);
    expect(repository.savedItems.single.timeMinutes, 540);
  });

  for (final top in [false, true]) {
    testWidgets('непрерывное движение пальцем за флажок, верхний = $top',
        (tester) async {
      final repository = await openEntry(tester);
      await tester.tap(find.text('Встреча'));
      await tester.pumpAndSettle();
      final flag = find.byType(DayTimelineHandle).at(top ? 0 : 1);
      final start = tester.getCenter(flag);
      final grip = await tester.startGesture(start);
      await tester.pump(const Duration(milliseconds: 550));
      for (var i = 1; i <= 4; i++) {
        await grip.moveTo(start + Offset(0, (top ? -8 : 8) * i.toDouble()));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await grip.up();
      await tester.pumpAndSettle();
      expect(repository.savedItems.single.timeMinutes, top ? 510 : 540);
      expect(repository.savedItems.single.endMinutes, top ? 600 : 630);
    });
  }

  for (final selectFirst in [false, true]) {
    testWidgets('мышь двигает событие сразу, выбранное заранее = $selectFirst',
        (tester) async {
      final repository = await openEntry(tester);
      final card = find.text('Встреча');
      if (selectFirst) await click(tester, tester.getCenter(card));
      final move = await drag(tester, tester.getCenter(card), 64);
      expect(repository.savedItems.single.timeMinutes, 540);
      await move.up();
      await tester.pumpAndSettle();
      expect(repository.savedItems.single.timeMinutes, 600);
      expect(repository.savedItems.single.endMinutes, 660);
      final end = tester.getCenter(find.byType(DayTimelineHandle).last);
      final resize = await drag(tester, end, 32);
      await resize.up();
      await tester.pumpAndSettle();
      expect(repository.savedItems.single.timeMinutes, 600);
      expect(repository.savedItems.single.endMinutes, 690);
      expect(tester.takeException(), isNull);
    });
  }

  for (final top in [true, false]) {
    for (final cancel in [true, false]) {
      testWidgets('мышь у края шкалы, верх = $top, отмена = $cancel',
          (tester) async {
        final repository = await openEntry(tester);
        final entry = find.text('Встреча');
        final start = tester.getCenter(entry);
        final scale = Scrollable.of(tester.element(entry)).position;
        final before = scale.pixels;
        final end =
            top ? 8.0 : tester.getSize(find.byType(DayTimeline)).height - 8;
        final pointer = await drag(tester, start, end - start.dy);
        final reached = scale.pixels;
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        if (top) {
          expect(scale.pixels, lessThan(reached));
        } else {
          expect(scale.pixels, greaterThan(reached));
        }
        expect(repository.savedItems.single.timeMinutes, 540);
        final offset = scale.pixels;
        if (cancel) {
          await pointer.cancel();
        } else {
          await pointer.up();
        }
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 300));
        expect(scale.pixels, offset);
        final record = repository.savedItems.single;
        if (cancel) {
          expect(record.timeMinutes, 540);
          expect(record.endMinutes, 600);
        } else {
          final minutes = 540 +
              (end - start.dy + offset - before) * 60 / dayTimelineHourHeight;
          expect(record.timeMinutes, closeTo(minutes, 8));
          expect(record.endMinutes! - record.timeMinutes!, 60);
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
