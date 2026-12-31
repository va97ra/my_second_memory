import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ez_domain/ez_domain.dart';
import '../../memory_items/memory_items.dart';
import '../../recurrence/recurrence.dart';
import '../../search/search.dart';
import 'feed_providers.dart';

// Что лежит на странице ленты: какой период открыт и какие записи в него
// попали. Выбор человека — день, фильтр и запрос — живёт рядом, в
// `feed_providers.dart`; отсюда только раскладка по этому выбору.

@immutable
class FeedPeriodQuery {
  const FeedPeriodQuery({
    required this.anchorDate,
    this.start,
    this.end,
  });

  factory FeedPeriodQuery.fromState(FeedViewState state) {
    final anchor = _dateOnly(state.anchorDate);
    if (state.allDates) return FeedPeriodQuery(anchorDate: anchor);
    // Обычная лента показывает один день. Фильтр повторов раскрывает её на
    // тот период, в котором повтор вообще случается.
    return switch (state.filter.recurringFrequency) {
      null => FeedPeriodQuery(
          anchorDate: anchor,
          start: anchor,
          end: anchor,
        ),
      RecurrenceFrequency.monthly => FeedPeriodQuery(
          anchorDate: anchor,
          start: DateTime(anchor.year, anchor.month),
          end: DateTime(anchor.year, anchor.month + 1, 0),
        ),
      RecurrenceFrequency.yearly => FeedPeriodQuery(
          anchorDate: anchor,
          start: DateTime(anchor.year),
          end: DateTime(anchor.year, 12, 31),
        ),
    };
  }

  final DateTime anchorDate;
  final DateTime? start;
  final DateTime? end;
}

@immutable
class FeedLayout {
  const FeedLayout({
    required this.query,
    required this.groups,
    this.doneItemIds = const [],
  });

  final FeedPeriodQuery query;
  final List<FeedGroupLayout> groups;

  /// Выполненные записи: идут одним списком под полосой, ниже всех групп.
  final List<String> doneItemIds;

  int get itemCount => groups.fold<int>(
      doneItemIds.length, (count, group) => count + group.itemIds.length);

  List<String> get itemIds => [
        for (final group in groups) ...group.itemIds,
        ...doneItemIds,
      ];

  /// С какой группы начинаются сегодня и прошлое: всё, что выше, — будущее.
  /// Страница будущего месяца будущая вся, и её читают с начала; среди всех дат
  /// сегодняшний день нужен, даже если записи есть только впереди.
  int todayGroupIndex(DateTime today, {required bool allDates}) {
    final index = groups.indexWhere((group) => !group.period.isAfter(today));
    if (index >= 0) return index;
    return allDates ? groups.length : 0;
  }
}

@immutable
class FeedGroupLayout {
  const FeedGroupLayout({required this.period, required this.itemIds});

  final DateTime period;
  final List<String> itemIds;
}

final feedLayoutProvider = Provider<FeedLayout>((ref) {
  final state = ref.watch(feedViewProvider);
  final query = FeedPeriodQuery.fromState(state);

  final matches = state.hasQuery
      ? ref.watch(
          matchingRecordIdsProvider((SearchSection.feed, state.searchQuery)))
      : null;
  final start = query.start;
  final end = query.end;
  final source = <MemoryItem>[];
  if (state.allDates) {
    source
      ..addAll(
        ref.watch(
            memoryItemsIndexProvider.select((index) => index.byId.values)),
      )
      ..addAll(ref.watch(nextRecurrenceItemsProvider));
  } else {
    final itemsByDate = ref.watch(memoryItemsByDateProvider);
    for (var day = start!;
        !day.isAfter(end!);
        day = DateTime(day.year, day.month, day.day + 1)) {
      source.addAll(itemsByDate[dateKey(day)] ?? const []);
    }
    // Проекция уже пропускает даты, у которых есть сохранённая запись,
    // поэтому два источника не спорят между собой.
    source.addAll(ref
        .watch(recurrenceItemsForRangeProvider(RecurrenceRange(start, end))));
  }
  final sealing = ref.watch(sealingItemsProvider);
  final byId = <String, MemoryItem>{};
  for (final item in source) {
    if (item.isUndated || item.isArchived) continue;
    final date = _dateOnly(item.memoryDate);
    if (start != null && (date.isBefore(start) || date.isAfter(end!))) continue;
    if (!matchesFeedFilter(item, state.filter, sealing: sealing)) continue;
    if (matches != null && !matches.contains(item.id)) continue;
    byId[item.id] = item;
  }

  final items = splitDoneItems(
    byId.values.toList()..sort(compareDatedItems),
    state.filter,
    sealing: sealing,
  );
  final grouped = <DateTime, List<String>>{};
  for (final item in items.active) {
    final period = !state.allDates &&
            state.filter.recurringFrequency == RecurrenceFrequency.yearly
        ? DateTime(item.memoryDate.year, item.memoryDate.month)
        : _dateOnly(item.memoryDate);
    grouped.putIfAbsent(period, () => <String>[]).add(item.id);
  }

  return FeedLayout(
    query: query,
    groups: [
      for (final entry in grouped.entries)
        FeedGroupLayout(period: entry.key, itemIds: entry.value),
    ],
    doneItemIds: [for (final item in items.done) item.id],
  );
});

/// Чем позже день, тем выше: будущее сверху. Внутри дня порядок обычный, утро
/// выше вечера.
int compareDatedItems(MemoryItem left, MemoryItem right) {
  final byDate =
      _dateOnly(right.memoryDate).compareTo(_dateOnly(left.memoryDate));
  if (byDate != 0) return byDate;
  final leftTime = left.timeMinutes;
  final rightTime = right.timeMinutes;
  if (leftTime != null || rightTime != null) {
    if (leftTime == null) return 1;
    if (rightTime == null) return -1;
    final byTime = leftTime.compareTo(rightTime);
    if (byTime != 0) return byTime;
  }
  final byPriority = right.priority.compareTo(left.priority);
  if (byPriority != 0) return byPriority;
  return left.createdAt.compareTo(right.createdAt);
}

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);
