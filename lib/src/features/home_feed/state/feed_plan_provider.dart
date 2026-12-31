import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/state/clock_provider.dart';
import '../../memory_items/memory_items.dart';
import '../../recurrence/recurrence.dart';
import 'feed_layout_provider.dart';
import 'feed_providers.dart';

/// Как идёт период на странице. `null` — показаны все даты сразу.
final feedPlanProvider = Provider.autoDispose<DayPlan?>((ref) {
  if (ref.watch(feedViewProvider.select((view) => view.allDates))) return null;
  final layout = ref.watch(feedLayoutProvider);
  return DayPlan.of(
    [
      for (final id in layout.itemIds)
        if (ref.watch(memoryItemByIdProvider(id)) case final item?) item,
    ],
    now: ref.watch(minuteProvider),
  );
});

/// Что ждёт завтра. Дни рождения первыми: их встречают весь день.
final feedTomorrowProvider = Provider.autoDispose<List<String>>((ref) {
  final day = ref.watch(
    minuteProvider.select((now) => DateTime(now.year, now.month, now.day + 1)),
  );
  final items = [
    ...?ref.watch(memoryItemsByDateProvider)[dateKey(day)],
    ...ref.watch(recurrenceItemsForRangeProvider(RecurrenceRange(day, day))),
  ].where((item) => !item.isArchived && !item.isDone && !item.isUndated);
  int rank(MemoryItem item) => item.type == MemoryType.birthday ? 0 : 1;
  final ordered = items.toList()
    ..sort((left, right) {
      final byRank = rank(left).compareTo(rank(right));
      return byRank != 0 ? byRank : compareDatedItems(left, right);
    });
  return [for (final item in ordered) item.id];
});
