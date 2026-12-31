import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/state/memory_items_controller.dart';
import 'package:ezhednevnik_v2/src/features/recurrence/state/recurrence_providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/memory_items_test_support.dart';
import '../../support/provider_test_support.dart';
import '../../support/recurrence_test_support.dart';

class _Observer extends DeletionObserver {
  _Observer() : super({});
  final removedSeries = <String>[];
  int retired = 0;

  @override
  Future<void> memoryDeleted(String id, DateTime deletedAt) async {
    retired++;
    await super.memoryDeleted(id, deletedAt);
  }

  final seriesMarkers = <String, DateTime>{};

  @override
  Future<Map<String, DateTime>> recurrenceSeriesDeletions() async =>
      Map.unmodifiable(seriesMarkers);

  @override
  Future<void> recurrenceSeriesDeleted(String id, DateTime deletedAt) async {
    removedSeries.add(id);
    seriesMarkers[id] = deletedAt;
  }
}

class _FullDisk extends FakeMemoryRepository {
  _FullDisk([super.items = const []]);

  @override
  Future<void> upsert(MemoryItem item) async => throw StateError('No space');
}

class _NoExceptions extends LocalRecurrenceExceptionRepository {
  @override
  Future<void> upsertAll(List<RecurrenceOccurrenceException> incoming) async =>
      throw StateError('No space');
}

class _NoMarker extends _Observer {
  @override
  Future<void> recurrenceSeriesDeleted(String id, DateTime deletedAt) async =>
      throw StateError('No space');
}

void main() {
  final series = seriesWithMedia().series;
  final template = series.template;
  final later = series.updatedAt.add(const Duration(seconds: 3));
  final standalone = template.copyWith(
    clearSeries: true,
    clearRepeatRule: true,
    title: 'Исправлено',
    updatedAt: later,
    imagePaths: const ['edited.jpg'],
  );
  void seed(List<MemoryItem> items) {
    SharedPreferences.setMockInitialValues({
      'memory_items_v1': encodeItems(items),
      LocalRecurrenceRepository.storageKey: encodeSeries([series]),
      LocalRecurrenceExceptionRepository.storageKey: '[]',
    });
  }

  test('сбой записи при снятии повтора не отправляет удаление серии', () async {
    seed([]);
    final observer = _Observer();
    final c = testContainer(memories: _FullDisk(), sync: observer);
    final controller = c.read(recurrenceSeriesControllerProvider.notifier);
    await controller.load();
    await expectLater(controller.clearFrequency(template), throwsStateError);
    expect(observer.removedSeries, isEmpty);
    expect(controller.state.single.id, series.id);
    expect(c.read(memoryItemsControllerProvider), isEmpty);
  });

  test('обрыв после записи одиночной версии не стирает её при перезапуске',
      () async {
    seed([standalone]);
    final observer = _Observer()
      ..seriesMarkers[series.id] = standalone.updatedAt;
    for (var launch = 0; launch < 2; launch++) {
      final c = testContainer(sync: observer);
      final controller = c.read(recurrenceSeriesControllerProvider.notifier);
      await controller.load();
      expect(c.read(memoryItemsControllerProvider).single.toJson(),
          standalone.toJson());
      expect(observer.deletedAtById, isEmpty);
      expect(controller.state, isEmpty);
    }
    expect(observer.removedSeries, isEmpty,
        reason: 'отметка уже была записана');
  });

  test('совпадение ID без точной отметки не доказывает удаление', () async {
    for (final row in [
      standalone,
      standalone.copyWith(seriesId: 'another'),
      standalone.copyWith(updatedAt: series.updatedAt),
    ]) {
      seed([row]);
      final observer = _Observer()
        ..seriesMarkers[series.id] =
            series.updatedAt.subtract(const Duration(seconds: 2));
      final c = testContainer(sync: observer);
      final controller = c.read(recurrenceSeriesControllerProvider.notifier);
      await controller.load();
      expect(controller.state.single.id, series.id);
      expect(
          c.read(memoryItemsControllerProvider).single.toJson(), row.toJson());
      expect(observer.deletedAtById, isEmpty);
    }
  });

  test('после двух отказов сохранения остаётся последняя записанная версия',
      () async {
    seed([]);
    final repo = _FullDisk([standalone]);
    final c = testContainer(memories: repo);
    final controller = c.read(memoryItemsControllerProvider.notifier);
    await controller.load();
    await Future.wait([
      for (final title in ['первая', 'вторая'])
        expectLater(controller.update(standalone.copyWith(title: title)),
            throwsStateError),
    ]);
    expect(
        c.read(memoryItemsControllerProvider).single.title, standalone.title);
    expect(repo.items.single.title, standalone.title);
  });

  test('отказ записи отметки оставляет исходную серию и сохранённую правку',
      () async {
    seed([]);
    final observer = _NoMarker();
    final first = testContainer(sync: observer);
    final controller = first.read(recurrenceSeriesControllerProvider.notifier);
    await controller.load();
    await expectLater(
        controller.clearFrequency(template
            .copyWith(title: 'Новый текст', imagePaths: const ['recent.jpg'])),
        throwsStateError);
    for (var i = 0; i < 2; i++) {
      final c = testContainer(sync: observer);
      await c.read(recurrenceSeriesControllerProvider.notifier).load();
      expect(c.read(recurrenceSeriesControllerProvider).single.id, series.id);
      final item = c.read(memoryItemsControllerProvider).single;
      expect(item.title, 'Новый текст');
      expect(item.imagePaths, ['recent.jpg']);
      expect(item.seriesId, isNull);
      expect(observer.retired, 0);
    }
  });

  test('отказ сохранения исключения не удаляет исходную строку и фото',
      () async {
    final row = template.copyWith(
        title: 'Новый текст',
        updatedAt: later,
        imagePaths: const ['recent.jpg']);
    seed([row]);
    final observer = _Observer();
    final first = testContainer(sync: observer, exceptions: _NoExceptions());
    await expectLater(
        first.read(recurrenceSeriesControllerProvider.notifier).load(),
        throwsStateError);
    expect(observer.retired, 0);
    expect((await const LocalMemoryRepository().loadAll()).single.toJson(),
        row.toJson());
    final second = testContainer(sync: observer);
    await second.read(recurrenceSeriesControllerProvider.notifier).load();
    final item = second.read(recurrenceProjectionProvider).itemById(row.id)!;
    expect(item.title, row.title);
    expect(item.imagePaths, row.imagePaths);
    expect(observer.retired, 1);
  });

  test('старый перенос с пустой отметкой отличается от явного удаления',
      () async {
    for (final skipped in [true, false]) {
      final moved = template.copyWith(
          memoryDate: series.startDate.add(const Duration(days: 1)));
      final marker = RecurrenceOccurrenceException(
        id: recurrenceExceptionId(series.id, series.startDate),
        seriesId: series.id,
        occurrenceDate: series.startDate,
        kind: RecurrenceOccurrenceExceptionKind.skipped,
        item: skipped ? moved : null,
        createdAt: later,
        updatedAt: later,
      );
      SharedPreferences.setMockInitialValues({
        'memory_items_v1': encodeItems([moved]),
        LocalRecurrenceRepository.storageKey: encodeSeries([series]),
        LocalRecurrenceExceptionRepository.storageKey:
            encodeExceptions([marker]),
      });
      final observer = _Observer();
      for (var run = 0; run < 3; run++) {
        final c = testContainer(sync: observer);
        await c.read(recurrenceSeriesControllerProvider.notifier).load();
        final item = c.read(recurrenceProjectionProvider).itemById(moved.id);
        expect(item?.memoryDate, skipped ? null : moved.memoryDate);
        expect(observer.retired, 1);
        expect(c.read(recurrenceExceptionControllerProvider).single.isSkipped,
            skipped);
      }
    }
  });

  test('устаревшая отметка не удаляет более свежую серию', () async {
    final origin = standalone.copyWith(
        updatedAt: series.updatedAt.subtract(const Duration(seconds: 1)));
    seed([origin]);
    final observer = _Observer()..seriesMarkers[series.id] = origin.updatedAt;
    final c = testContainer(sync: observer);
    final controller = c.read(recurrenceSeriesControllerProvider.notifier);
    await controller.load();
    expect(controller.state.single.id, series.id);
    expect(c.read(memoryItemsControllerProvider).single.title, origin.title);
  });

  test('перенос длительности и голоса из старой строки переживает перезапуск',
      () async {
    final row = template.copyWith(
      timeMinutes: 510,
      endMinutes: 600,
      updatedAt: later,
      voiceNotes: const [VoiceNote(reference: 'new.wav', durationSeconds: 15)],
    );
    seed([row]);
    final observer = _Observer();
    for (var run = 0; run < 2; run++) {
      final c = testContainer(sync: observer);
      await c.read(recurrenceSeriesControllerProvider.notifier).load();
      final item = c.read(recurrenceProjectionProvider).itemById(row.id)!;
      expect(item.endMinutes, 600);
      expect(item.voiceNotes, row.voiceNotes);
      expect(item.imagePaths, row.imagePaths);
      expect(c.read(memoryItemsControllerProvider), isEmpty);
    }
  });

  test('перенос первой даты без правки текста не возвращается к старой дате',
      () async {
    final moved = template.copyWith(
        memoryDate: template.memoryDate.add(const Duration(days: 1)),
        updatedAt: later);
    seed([moved]);
    final observer = _Observer();
    for (var i = 0; i < 3; i++) {
      final c = testContainer(sync: observer);
      await c.read(recurrenceSeriesControllerProvider.notifier).load();
      final projection = c.read(recurrenceProjectionProvider);
      final record = projection.itemById(template.id)!;
      expect(record.memoryDate, moved.memoryDate);
      expect(projection.itemsForRange(series.startDate, series.startDate),
          isEmpty);
      expect(
          projection
              .itemsForRange(moved.memoryDate, moved.memoryDate)
              .single
              .id,
          template.id);
      expect(observer.retired, 1);
    }
  });

  for (final newerRow in [true, false]) {
    test(
        'свежая правка первого повтора переживает снятие старой строки (строка новее $newerRow)',
        () async {
      final old = template.copyWith(title: 'Было');
      final newest = template.copyWith(
          title: 'Оставить',
          updatedAt: later,
          imagePaths: const ['latest.jpg']);
      final row = newerRow ? newest : old;
      final markerItem = newerRow ? old : newest;
      final marker = RecurrenceOccurrenceException(
        id: recurrenceExceptionId(series.id, series.startDate),
        seriesId: series.id,
        occurrenceDate: series.startDate,
        kind: RecurrenceOccurrenceExceptionKind.modified,
        item: markerItem,
        createdAt: template.createdAt,
        updatedAt: markerItem.updatedAt,
      );
      SharedPreferences.setMockInitialValues({
        'memory_items_v1': encodeItems([row]),
        LocalRecurrenceRepository.storageKey: encodeSeries([series]),
        LocalRecurrenceExceptionRepository.storageKey:
            encodeExceptions([marker]),
      });
      final observer = _Observer();
      for (var i = 0; i < 3; i++) {
        final c = testContainer(sync: observer);
        await c.read(recurrenceSeriesControllerProvider.notifier).load();
        final projection = c.read(recurrenceProjectionProvider);
        final entry = projection.itemById(template.id);
        expect(entry?.title, newest.title, reason: 'запуск $i');
        expect(entry?.imagePaths, newest.imagePaths);
        final stored = c.read(recurrenceExceptionControllerProvider).single;
        expect(stored.survivesMemoryDeletion, isTrue);
        expect(stored.updatedAt.isAfter(marker.updatedAt), isTrue,
            reason: 'облако пропустит защиту при прежней метке времени');
        expect(stored.updatedAt,
            newerRow ? later : later.add(const Duration(microseconds: 1)));
        expect(observer.retired, 1);
        expect(c.read(memoryItemsControllerProvider), isEmpty);
        expect(c.read(recurrenceSeriesControllerProvider).single.template.title,
            template.title);
      }
    });
  }

  test('прерванное включение повтора не оставляет второй экземпляр', () async {
    final row = template.copyWith(
      clearSeries: true,
      clearRepeatRule: true,
      updatedAt: series.updatedAt.subtract(const Duration(seconds: 1)),
    );
    seed([row]);
    final c = testContainer();
    final controller = c.read(recurrenceSeriesControllerProvider.notifier);
    await controller.load();
    expect(c.read(memoryItemsControllerProvider), isEmpty);
    expect(controller.state.single.template.toJson(), template.toJson());
  });

  test('старая строка с изменённым окончанием не является копией шаблона',
      () async {
    final expected = occurrenceFromSeries(series, series.startDate);
    for (final item in [
      expected.copyWith(endMinutes: 630),
      expected.copyWith(voiceNotes: const [
        VoiceNote(reference: 'record.wav', durationSeconds: 17)
      ]),
    ]) {
      expect(isUntouchedGeneratedOccurrence(item, expected), isFalse);
    }
    final voice = expected.copyWith(voiceNotes: const [
      VoiceNote(reference: 'record.wav', durationSeconds: 20)
    ]);
    expect(
        isUntouchedGeneratedOccurrence(
            voice.copyWith(voiceNotes: const [
              VoiceNote(reference: 'record.wav', durationSeconds: 30)
            ]),
            voice),
        isFalse);
  });
}
