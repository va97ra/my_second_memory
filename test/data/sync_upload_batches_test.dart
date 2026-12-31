import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/recurrence_test_support.dart';
import '../support/sync_test_support.dart';

/// Облако, которое обрывает одну отправку из нескольких.
class _DroppingRemote extends SyncRemote {
  _DroppingRemote({required this.failingCall});

  final int failingCall;
  var _calls = 0;

  @override
  Future<void> applyEntities(List<SyncRemoteEntity> entities) async {
    if (++_calls == failingCall) throw StateError('connection dropped');
    await super.applyEntities(entities);
  }
}

/// О6: изменения уходят пачками по 200. Первая заливка большого дневника не
/// упирается в один вызов, а оборванная пачка не заставляет слать заново то,
/// что уже в облаке.
void main() {
  final cipher = AppCipher.fromKeyBytes(List.filled(32, 8));
  final date = DateTime.utc(2026, 11, 12, 9);
  final diary = [
    for (var index = 0; index < 450; index++)
      memoryItem('record-$index', 'Запись $index', date),
  ];

  Future<void> run(SyncRemote remote, CloudSnapshot snapshot) => sync(
        remote: remote,
        cipher: cipher,
        tombstones: MemoryTombstoneStore(),
        memoryItems: diary,
        shifts: const [],
        replaceShifts: (_) async {},
        accounts: const [],
        replaceAccounts: (_) async {},
        snapshot: snapshot,
      );

  test('обрыв на границе пачек не удаляет строку раньше серии и её правки',
      () async {
    final remote = _DroppingRemote(failingCall: 2);
    final snapshot = CloudSnapshot();
    final store = MemoryTombstoneStore();
    final series = seriesWithMedia().series;
    final origin = series.originItemId;
    final marker = RecurrenceOccurrenceException(
      id: recurrenceExceptionId(series.id, series.startDate),
      seriesId: series.id,
      occurrenceDate: series.startDate,
      kind: RecurrenceOccurrenceExceptionKind.modified,
      item: series.template.copyWith(title: 'Свежее', updatedAt: date),
      survivesMemoryDeletion: true,
      createdAt: date,
      updatedAt: date,
    );
    await store.markDeleted('user', origin, date);
    Future<void> send() => sync(
          remote: remote,
          cipher: cipher,
          tombstones: store,
          memoryItems: diary.take(199).toList(),
          shifts: const [],
          replaceShifts: (_) async {},
          accounts: const [],
          replaceAccounts: (_) async {},
          recurrenceSeries: [series],
          recurrenceExceptions: [marker],
          snapshot: snapshot,
        );
    await expectLater(send(), throwsStateError);
    final key = 'memory_item:$origin';
    expect(remote.storedEntities[key]?.deletedAt, isNull);
    await send();
    expect(remote.storedEntities[key]?.deletedAt, date);
    expect(remote.storedEntities['recurrence_series:${series.id}'], isNotNull);
    expect(
        remote.storedEntities['recurrence_exception:${marker.id}'], isNotNull);
    expect(remote.appliedBatches, [200, 2]);
  });

  test('450 changes go in batches of 200', () async {
    final remote = SyncRemote();

    await run(remote, CloudSnapshot());

    expect(remote.appliedBatches, [200, 200, 50]);
    expect(remote.storedEntities, hasLength(450));
  });

  test('after a dropped batch only the rest is sent again', () async {
    final remote = _DroppingRemote(failingCall: 3);
    final snapshot = CloudSnapshot();

    await expectLater(run(remote, snapshot), throwsStateError);
    expect(remote.storedEntities, hasLength(400));

    await run(remote, snapshot);

    expect(remote.appliedBatches.last, 50);
    expect(remote.storedEntities, hasLength(450));
  });
}
