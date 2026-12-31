import 'dart:convert';

import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/app/app.dart';
import 'package:ezhednevnik_v2/src/app/local_storage_scope_provider.dart';
import 'package:ezhednevnik_v2/src/features/home_feed/state/feed_layout_provider.dart';
import 'package:ezhednevnik_v2/src/features/home_feed/state/feed_providers.dart';
import 'package:ezhednevnik_v2/src/features/home_feed/ui/widgets/feed_group_divider.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/memory_items.dart';
import 'package:ezhednevnik_v2/src/features/recurrence/recurrence.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();

  testWidgets('«Все записи» показывает все даты, «День» — один день',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final today = DateTime.now();
    MemoryItem item(String id, DateTime day) => MemoryItem(
        id: id,
        type: MemoryType.task,
        title: id,
        body: '',
        memoryDate: day,
        createdAt: today,
        updatedAt: today);
    final repo = EmptyMemoryRepository()
      ..savedItems = [
        item('today', today),
        item('past', DateTime(2020, 1, 2)),
        item('future', DateTime(2030, 1, 2)),
      ];
    await tester.pumpWidget(testProviderScope(overrides: [
      memoryRepositoryProvider.overrideWithValue(repo),
      securityServiceProvider.overrideWithValue(UnlockedSecurityService())
    ], child: const EzhednevnikV2App()));
    await tester.pumpAndSettle();
    await openTab(tester, 'feed');
    final filter = find.byKey(const ValueKey('feed_filter'));
    final c = ProviderScope.containerOf(tester.element(filter));
    expect(c.read(feedLayoutProvider).itemIds, ['today']);

    // Выполненная запись уходит вниз, под полосу, а не остаётся среди дат.
    await c.read(memoryItemsControllerProvider.notifier).toggleDone('past');
    await tester.pumpAndSettle();

    await tester.tap(filter);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Все записи').last);
    await tester.pumpAndSettle();
    final all = c.read(feedLayoutProvider);
    expect(all.groups.expand((group) => group.itemIds), ['future', 'today']);
    expect(all.doneItemIds, ['past']);
    expect(find.text('Выполненные'), findsOneWidget);
    expect(find.text('Все даты'), findsOneWidget);
    expect(find.byType(FeedGroupDivider), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('feed_return_to_today')));
    await tester.pumpAndSettle();
    expect(c.read(feedLayoutProvider).itemIds, ['today']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a query opens all saved dates and closing restores the day',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final today = DateTime.now();
    MemoryItem item(String id, DateTime day,
            {bool archived = false, bool undated = false}) =>
        MemoryItem(
            id: id,
            type: MemoryType.task,
            title: id,
            body: '',
            memoryDate: day,
            status: archived ? MemoryStatus.archived : MemoryStatus.active,
            isUndated: undated,
            createdAt: today,
            updatedAt: today);
    final repo = EmptyMemoryRepository()
      ..savedItems = [
        item('today', today),
        item('past', DateTime(2020, 1, 2)),
        item('future', DateTime(2030, 1, 2)),
        item('archive', today, archived: true),
        item('note', today, undated: true)
      ];
    await tester.pumpWidget(testProviderScope(overrides: [
      memoryRepositoryProvider.overrideWithValue(repo),
      securityServiceProvider.overrideWithValue(UnlockedSecurityService())
    ], child: const EzhednevnikV2App()));
    await tester.pumpAndSettle();
    await openTab(tester, 'feed');
    final button = find.byKey(const ValueKey('feed_search'));
    expect(button, findsOneWidget);
    final c = ProviderScope.containerOf(tester.element(button));
    final anchor = c.read(feedViewProvider).anchorDate;
    await tester.tap(button);
    await tester.pumpAndSettle();
    // Пустая строка ничего не ищет: под ней остаётся открытый день.
    expect(c.read(feedViewProvider).allDates, isFalse);
    expect(c.read(feedLayoutProvider).itemIds, ['today']);

    // Буква есть в записке, но записка без даты в поиск по датам не входит.
    await tester.enterText(
        find.byKey(const ValueKey('feed_search_field')), 't');
    await tester.pumpAndSettle();
    expect(c.read(feedViewProvider).allDates, isTrue);
    final layout = c.read(feedLayoutProvider);
    expect(layout.itemIds, ['future', 'today', 'past']);
    expect(layout.groups.length, 3);
    expect(find.byType(FeedGroupDivider), findsWidgets);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(c.read(feedLayoutProvider).itemIds, ['today']);
    expect(c.read(feedViewProvider).anchorDate, anchor);
    expect(tester.takeException(), isNull);
  });

  test('«Все записи» скрывает пропущенную строку вхождения повтора',
      () async {
    final start = DateTime(2026, 1, 10);
    final skippedDate = DateTime(2026, 2, 10);
    final template = MemoryItem(
      id: 'origin',
      type: MemoryType.task,
      title: 'Повтор',
      body: 'Повтор',
      memoryDate: start,
      createdAt: start,
      updatedAt: start,
      seriesId: 'series',
      repeatRule: RecurrenceFrequency.monthly.name,
    );
    final series = RecurrenceSeries(
      id: 'series',
      frequency: RecurrenceFrequency.monthly,
      template: template,
      startDate: start,
      originItemId: 'origin',
      createdAt: start,
      updatedAt: start,
    );
    final legacySkippedRow = template.copyWith(
      id: occurrenceId('series', skippedDate),
      title: 'Пропущенное вхождение',
      memoryDate: skippedDate,
      isGeneratedOccurrence: true,
    );
    final skippedMarker = RecurrenceOccurrenceException(
      id: recurrenceExceptionId('series', skippedDate),
      seriesId: 'series',
      occurrenceDate: skippedDate,
      kind: RecurrenceOccurrenceExceptionKind.skipped,
      item: legacySkippedRow,
      createdAt: skippedDate,
      updatedAt: skippedDate,
    );
    SharedPreferences.setMockInitialValues({
      LocalRecurrenceRepository.storageKey: jsonEncode([series.toJson()]),
      LocalRecurrenceExceptionRepository.storageKey:
          jsonEncode([skippedMarker.toJson()]),
    });
    final repo = EmptyMemoryRepository();
    final container = ProviderContainer(overrides: [
      localStorageScopeFactoryProvider.overrideWithValue(
        TestLocalStorageScope.new,
      ),
      memoryRepositoryProvider.overrideWithValue(repo),
    ]);
    addTearDown(container.dispose);

    await container.read(memoryItemsLoadProvider.future);
    await container.read(recurrenceSeriesControllerProvider.notifier).load();
    await container.read(recurrenceExceptionControllerProvider.notifier).load();
    // Симулируем приход устаревшей пропущенной строки после стартовой чистки
    // (например, после облачной синхронизации со старого устройства).
    await container
        .read(memoryItemsControllerProvider.notifier)
        .add(legacySkippedRow);
    container.read(feedViewProvider.notifier).selectFilter(FeedFilter.all);

    expect(
      container.read(feedLayoutProvider).itemIds,
      isNot(contains(legacySkippedRow.id)),
    );
  });
}
