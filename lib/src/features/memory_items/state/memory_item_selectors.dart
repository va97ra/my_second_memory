import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ez_domain/ez_domain.dart';
import 'memory_items_controller.dart';
import '../../recurrence/recurrence.dart';

class MemoryItemsIndex {
  const MemoryItemsIndex({
    required this.byId,
    required this.byDate,
    required this.archived,
    required this.undatedNotes,
    required this.activeReminderDays,
  });

  factory MemoryItemsIndex.build(List<MemoryItem> items) {
    final byId = <String, MemoryItem>{};
    final byDate = <int, List<MemoryItem>>{};
    final archived = <MemoryItem>[];
    final undatedNotes = <MemoryItem>[];
    final activeReminderDays = <int>{};

    for (final item in items) {
      byId[item.id] = item;
      if (item.isArchived) {
        // Архив прячет запись отовсюду, кроме самого архива, и до тех пор,
        // пока её не восстановят: ни в сетке месяца, ни на экране дня, ни в
        // записках, ни в напоминаниях её быть не должно.
        archived.add(item);
        continue;
      }
      if (item.hasActiveReminder) {
        activeReminderDays.add(dateKey(item.remindAt!));
      }
      if (item.isUndated) {
        undatedNotes.add(item);
        continue;
      }
      byDate.putIfAbsent(dateKey(item.memoryDate), () => []).add(item);
    }

    undatedNotes.sort((left, right) {
      final byUpdated = right.updatedAt.compareTo(left.updatedAt);
      return byUpdated != 0
          ? byUpdated
          : right.createdAt.compareTo(left.createdAt);
    });

    return MemoryItemsIndex(
      byId: Map<String, MemoryItem>.unmodifiable(byId),
      byDate: Map<int, List<MemoryItem>>.unmodifiable({
        for (final entry in byDate.entries)
          entry.key: List<MemoryItem>.unmodifiable(entry.value),
      }),
      archived: List<MemoryItem>.unmodifiable(archived),
      undatedNotes: List<MemoryItem>.unmodifiable(undatedNotes),
      activeReminderDays: Set<int>.unmodifiable(activeReminderDays),
    );
  }

  final Map<String, MemoryItem> byId;
  final Map<int, List<MemoryItem>> byDate;
  final List<MemoryItem> archived;
  final List<MemoryItem> undatedNotes;
  final Set<int> activeReminderDays;
}

final memoryItemsIndexProvider = Provider<MemoryItemsIndex>((ref) {
  final occurrenceIndex =
      ref.watch(recurrenceProjectionProvider).occurrenceIndex;
  return MemoryItemsIndex.build([
    for (final item in ref.watch(memoryItemsControllerProvider))
      if (!occurrenceIndex.isSkippedPersisted(item)) item,
  ]);
});

final memoryItemByIdProvider = Provider.family<MemoryItem?, String>((ref, id) {
  final persisted = ref.watch(
    memoryItemsIndexProvider.select((index) => index.byId[id]),
  );
  return persisted ?? ref.watch(recurrenceItemByIdProvider(id));
});

final memoryItemsByDateProvider = Provider<Map<int, List<MemoryItem>>>((ref) {
  return ref.watch(memoryItemsIndexProvider.select((index) => index.byDate));
});

final memoryItemsForDayProvider =
    Provider.family<List<MemoryItem>, DateTime>((ref, date) {
  final day = DateTime(date.year, date.month, date.day);
  final persisted =
      ref.watch(memoryItemsByDateProvider)[dateKey(day)] ?? const [];
  final projected = ref.watch(
    recurrenceItemsForRangeProvider(RecurrenceRange(day, day)),
  );
  return [...persisted, ...projected];
});

/// Everything the archive shows. A recurring occurrence is archived by writing
/// an override, not by keeping a row, so the markers have to be read too or
/// archiving one would look like losing it.
List<MemoryItem> archivedMemoryItems({
  required List<MemoryItem> rows,
  required List<RecurrenceSeries> series,
  required List<RecurrenceOccurrenceException> exceptions,
}) {
  final index = RecurrenceOccurrenceIndex(
    series: series,
    exceptions: exceptions,
  );
  final liveSeriesIds = {
    for (final entry in series)
      if (entry.isEnabled) entry.id,
  };
  final result = <String, MemoryItem>{for (final row in rows) row.id: row};
  for (final exception in exceptions) {
    final item = exception.item;
    if (exception.isSkipped ||
        item == null ||
        !item.isArchived ||
        !liveSeriesIds.contains(exception.seriesId) ||
        index.isSuppressedModified(exception)) {
      continue;
    }
    result[item.id] = item;
  }
  // Как в ленте: чем позже день, тем выше.
  return result.values.toList(growable: false)
    ..sort((a, b) => b.memoryDate.compareTo(a.memoryDate));
}

final archivedMemoryItemsProvider = Provider<List<MemoryItem>>((ref) {
  return archivedMemoryItems(
    rows: ref.watch(memoryItemsIndexProvider.select((index) => index.archived)),
    series: ref.watch(recurrenceSeriesControllerProvider),
    exceptions: ref.watch(recurrenceExceptionControllerProvider),
  );
});

final undatedNotesProvider = Provider<List<MemoryItem>>((ref) {
  return ref.watch(
    memoryItemsIndexProvider.select((index) => index.undatedNotes),
  );
});

/// Записи календаря за промежуток дат, включая оба конца: сохранённые и
/// вхождения повторов. Одно место, где они сводятся: и месяц, и год берут их
/// отсюда.
final calendarItemsForRangeProvider =
    Provider.family<List<MemoryItem>, RecurrenceRange>((ref, range) {
  final itemsByDate = ref.watch(memoryItemsByDateProvider);
  final persisted = <MemoryItem>[];
  for (var day = range.start;
      !day.isAfter(range.end);
      day = calendarDayOffset(day, 1)) {
    persisted.addAll(itemsByDate[dateKey(day)] ?? const []);
  }
  final projected = ref.watch(recurrenceItemsForRangeProvider(range));
  return [...persisted, ...projected];
});

/// Календарю нужен и вечер накануне первого дня. В обычных выборках по
/// дате начала, напоминаниях и поиске вхождение остаётся единственным.
final calendarSpanningItemsProvider = Provider.autoDispose
    .family<List<MemoryItem>, RecurrenceRange>((ref, range) {
  final previous = calendarDayOffset(range.start, -1);
  final items = ref.watch(
    calendarItemsForRangeProvider(RecurrenceRange(previous, range.end)),
  );
  return [
    for (final item in items)
      if (!isSameDay(item.memoryDate, previous) || item.continuesNextDay) item,
  ];
});

/// Записи страницы месяца: шесть недель от понедельника первой.
final visibleCalendarItemsProvider =
    Provider.family<List<MemoryItem>, DateTime>((ref, month) {
  final firstOfMonth = DateTime(month.year, month.month);
  final gridStart = calendarDayOffset(
    firstOfMonth,
    DateTime.monday - firstOfMonth.weekday,
  );
  return ref.watch(
    calendarSpanningItemsProvider(
      RecurrenceRange(gridStart, calendarDayOffset(gridStart, 41)),
    ),
  );
});

/// Сколько месяцев осталось в сроке подписки у этого вхождения.
///
/// Срок принадлежит серии, поэтому ищется она, а не запись. Для всего, что не
/// подписка с повтором, срока нет.
int? subscriptionTermMonthsFor(
  List<RecurrenceSeries> allSeries,
  MemoryItem item,
) {
  if (item.type != MemoryType.payment ||
      item.paymentCategory != PaymentCategory.subscription.name ||
      item.seriesId == null) {
    return null;
  }
  for (final series in allSeries) {
    if (series.id == item.seriesId) {
      return series.subscriptionTermMonthsFrom(item.memoryDate);
    }
  }
  return null;
}
