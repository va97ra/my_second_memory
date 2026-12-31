import 'package:ez_domain/ez_domain.dart';

/// Копии самостоятельны, даже если скопирован один день серии.
List<MemoryItem> memoryCopies(
  MemoryItem source,
  Iterable<DateTime> dates, {
  required Iterable<String> existingIds,
  required DateTime now,
}) {
  final keys = dates.map(dateKey).toSet()..remove(dateKey(source.memoryDate));
  if (keys.isEmpty) return const [];
  final used = existingIds.toSet();
  final result = <MemoryItem>[];
  var index = 0;
  for (final key in keys) {
    final date = dateFromKey(key);
    final reminder = shiftedReminder(source, date);
    // Веб-часы могут вернуть одну миллисекунду двум соседним операциям.
    String id;
    do {
      id = '${now.microsecondsSinceEpoch}_${index++}';
    } while (!used.add(id));
    result.add(source.copyWith(
      id: id,
      memoryDate: date,
      createdAt: now,
      updatedAt: now,
      status: MemoryStatus.active,
      remindAt: reminder,
      clearReminder: reminder == null || !reminder.isAfter(now),
      clearSeries: true,
      clearRepeatRule: true,
      isGeneratedOccurrence: false,
    ));
  }
  return result;
}
