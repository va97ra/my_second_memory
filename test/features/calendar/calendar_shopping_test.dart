import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/app/app.dart';
import 'package:ezhednevnik_v2/src/features/calendar/state/calendar_year_data.dart';
import 'package:ezhednevnik_v2/src/features/calendar/ui/widgets/calendar_day_cell.dart';
import 'package:ezhednevnik_v2/src/features/calendar/ui/widgets/calendar_day_slot.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:ezhednevnik_v2/src/features/shopping/shopping.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();
  final now = DateTime.now();
  final day = DateTime(now.year, now.month, 12);
  final later = DateTime(now.year, now.month, 23);
  ShoppingList trip(String id, [DateTime? date]) => ShoppingList(
        id: id,
        title: 'Овощной рынок',
        plannedOn: date,
        createdAt: now,
        updatedAt: now,
      );

  Future<ProviderContainer> open(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(testProviderScope(overrides: [
      securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
    ], child: const EzhednevnikV2App()));
    await tester.pumpAndSettle();
    await openTab(tester, 'calendar');
    return ProviderScope.containerOf(
        tester.element(find.byType(CalendarDayCell).first));
  }

  Finder marker(DateTime date) => find.descendant(
        of: find
            .byWidgetPredicate((w) => w is CalendarDayCell && w.date == date),
        matching: find.byKey(const ValueKey('calendar_shopping')),
      );

  testWidgets('день закупки виден в месяце и открывает список без времени',
      (tester) async {
    final container = await open(tester);
    final controller = container.read(shoppingListsControllerProvider.notifier);
    await controller.save(trip('later'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('calendar_shopping')), findsNothing);
    await controller.save(trip('market', day));
    await tester.pumpAndSettle();
    expect(marker(day), findsOneWidget);
    expect(tester.getSemantics(marker(day)).label, contains('Покупки'));
    await tester.tap(marker(day));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('day_shopping_market')), findsOneWidget);
    expect(find.byKey(const ValueKey('day_shopping_later')), findsNothing);
  });

  testWidgets(
      'одна метка на день, перенос и удаление меняют только нужные ячейки',
      (tester) async {
    final container = await open(tester);
    final controller = container.read(shoppingListsControllerProvider.notifier);
    final rebuilt = <DateTime>{};
    debugOnRebuildDirtyWidget = (element, _) {
      final widget = element.widget;
      if (widget is CalendarDayCell) rebuilt.add(widget.date);
    };
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    await controller.save(trip('first', day));
    await tester.pumpAndSettle();
    expect(rebuilt, {day});
    rebuilt.clear();
    await controller.save(trip('second', day).copyWith(startMinutes: 480));
    await tester.pumpAndSettle();
    expect(marker(day), findsOneWidget);
    expect(rebuilt, isEmpty);
    expect(
        container.read(
            shoppingListsForDayProvider(day.add(const Duration(hours: 2)))),
        hasLength(2));
    await controller.delete('first');
    await tester.pumpAndSettle();
    expect(rebuilt, isEmpty);
    await controller.save(trip('second', later));
    await tester.pumpAndSettle();
    expect(rebuilt, {day, later});
    expect(marker(day), findsNothing);
    expect(marker(later), findsOneWidget);
    final year = calendarYearDataProvider(later.year);
    expect(container.read(year)[later.month - 1].cellFor(later).hasShopping,
        isTrue);
    await controller.delete('second');
    await tester.pumpAndSettle();
    expect(marker(later), findsNothing);
    expect(container.read(year)[later.month - 1].cellFor(later).hasShopping,
        isFalse);
  });

  testWidgets('день соседнего месяца остаётся пустым', (tester) async {
    final container = await open(tester);
    final days = tester
        .widgetList<CalendarDaySlot>(find.byType(CalendarDaySlot))
        .toList();
    final adjacent = days.where((w) => w.day.month != w.visibleMonth.month);
    if (adjacent.isEmpty) {
      await tester.tap(find.byKey(const ValueKey('calendar_next_month')));
      await tester.pumpAndSettle();
    }
    final neighbor = tester
        .widgetList<CalendarDaySlot>(find.byType(CalendarDaySlot))
        .firstWhere((w) => w.day.month != w.visibleMonth.month);
    await container
        .read(shoppingListsControllerProvider.notifier)
        .save(trip('outside', neighbor.day));
    await tester.pumpAndSettle();
    expect(marker(neighbor.day), findsNothing);
  });
}
