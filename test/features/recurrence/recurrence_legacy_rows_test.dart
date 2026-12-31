import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/state/memory_items_controller.dart';
import 'package:ezhednevnik_v2/src/features/recurrence/state/recurrence_providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/provider_test_support.dart';
import '../../support/recurrence_test_support.dart';

void main() {
  final fixture = seriesWithMedia();
  final series = fixture.series;
  final marker = fixture.override;
  final cached = occurrenceFromSeries(series, marker.occurrenceDate);
  final newer = marker.updatedAt.add(const Duration(days: 1));
  final edited = cached.copyWith(
      title: 'Новая правка', updatedAt: newer, imagePaths: const ['fresh.jpg']);

  Future<void> check(MemoryItem row, RecurrenceOccurrenceException existing,
      MemoryItem? expected,
      {DateTime? deletedAt}) async {
    SharedPreferences.setMockInitialValues({
      'memory_items_v1': encodeItems([row]),
      LocalRecurrenceRepository.storageKey: encodeSeries([series]),
      LocalRecurrenceExceptionRepository.storageKey:
          encodeExceptions([existing]),
    });
    final observer =
        DeletionObserver({if (deletedAt != null) row.id: deletedAt});
    DateTime? firstTime;
    for (var i = 0; i < 3; i++) {
      final c = testContainer(sync: observer);
      await c.read(recurrenceSeriesControllerProvider.notifier).load();
      final entry = c.read(recurrenceProjectionProvider).itemById(row.id);
      expect(entry?.title, expected?.title, reason: 'запуск $i');
      expect(entry?.imagePaths, expected?.imagePaths, reason: 'запуск $i');
      expect(c.read(memoryItemsControllerProvider), isEmpty);
      final stored = c.read(recurrenceExceptionControllerProvider).single;
      firstTime ??= stored.updatedAt;
      expect(stored.updatedAt, firstTime);
      expect(stored.isSkipped, expected == null);
      if (expected != null) {
        expect(stored.survivesMemoryDeletion, isTrue);
        expect(stored.updatedAt.isAfter(existing.updatedAt), isTrue);
      }
    }
  }

  test('позднее создание копии из шаблона не затирает фото у правки', () async {
    await check(cached.copyWith(updatedAt: newer), marker, marker.item);
  });

  test('позднее создание копии из шаблона не отменяет удаление', () async {
    await check(cached.copyWith(updatedAt: newer),
        marker.copyWith(kind: RecurrenceOccurrenceExceptionKind.skipped), null);
  });

  test('правка после отметки удаления сохраняется вместо старого пропуска',
      () async {
    await check(
        edited,
        marker.copyWith(kind: RecurrenceOccurrenceExceptionKind.skipped),
        edited);
  });

  test('удалённая правка не появляется снова из автоматической копии',
      () async {
    await check(cached.copyWith(updatedAt: newer), marker, null,
        deletedAt: newer);
  });

  test('явное удаление в момент правки не отменяется', () async {
    await check(
        edited,
        marker.copyWith(
            updatedAt: newer, kind: RecurrenceOccurrenceExceptionKind.skipped),
        null);
  });
}
