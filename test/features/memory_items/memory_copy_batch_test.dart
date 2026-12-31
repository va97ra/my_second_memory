import 'dart:async';

import 'package:drift/native.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_data/ez_data_io.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/state/memory_items_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/memory_items_test_support.dart';
import '../../support/provider_test_support.dart';

void main() {
  final date = DateTime(2095, 5, 6, 12);
  final next = DateTime(2095, 5, 7);
  final later = DateTime(2095, 5, 8);
  final item = MemoryItem(
    id: 'original',
    title: 'Билеты',
    type: MemoryType.note,
    body: '#поезд',
    tags: const ['поезд'],
    timeMinutes: 600,
    remindAt: DateTime(2095, 5, 6, 9, 30),
    memoryDate: date,
    createdAt: date,
    updatedAt: date,
  );
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Пустой выбор и исходный день не создают записей', () async {
    final db = FakeMemoryRepository([item]);
    final sync = _Sync();
    final ctl = testContainer(memories: db, sync: sync)
        .read(memoryItemsControllerProvider.notifier);
    expect(await ctl.duplicateToDates(item, []), isEmpty);
    expect(await ctl.duplicateToDates(item, [dateOnly(date)]), isEmpty);
    expect(db.upsertAllCount, 0);
    expect(sync.changes, 0);
    expect(ctl.items, [item]);
  });

  test('Одна операция на все уникальные дни без связи с повтором', () async {
    final db = FakeMemoryRepository([item]);
    final sync = _Sync();
    final reminders = FakeReminderScheduler();
    final ctl = testContainer(memories: db, sync: sync, reminders: reminders)
        .read(memoryItemsControllerProvider.notifier);
    final repeated = item.copyWith(
      repeatRule: 'daily',
      seriesId: 'series',
      isGeneratedOccurrence: true,
      status: MemoryStatus.done,
      imagePaths: ['test.jpg'],
    );
    final past = DateTime(2000, 2, 29);
    final copies = await ctl.duplicateToDates(repeated, [
      dateOnly(date),
      next,
      next.add(const Duration(hours: 2)),
      past,
      later
    ]);
    expect(
        copies.map((e) => e.memoryDate), unorderedEquals([next, later, past]));
    expect(db.upsertAllCount, 1);
    expect(db.items.map((e) => e.id).toSet(), hasLength(4));
    expect(sync.changes, 1);
    for (final entry in copies) {
      expect(entry.seriesId, isNull);
      expect(entry.repeatRule, isNull);
      expect(entry.isGeneratedOccurrence, isFalse);
      expect(entry.status, MemoryStatus.active);
      expect(entry.imagePaths, repeated.imagePaths);
      expect(entry.tags, item.tags);
      expect(
          entry.remindAt,
          entry.memoryDate == past
              ? null
              : DateTime(2095, 5, entry.memoryDate.day, 9, 30));
    }
    // Планировщик запускается после записи и не удерживает интерфейс.
    await Future<void>.delayed(Duration.zero);
    expect(
        reminders.scheduled,
        unorderedEquals(
            copies.where((e) => e.memoryDate != past).map((e) => e.id)));
  });

  for (final encrypted in [false, true]) {
    test('Отказ на второй копии откатывает всю пачку, PIN = $encrypted',
        () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final plain = SqliteMemoryRepository(database: db, closeDatabase: false);
      MemoryRepository repo = plain;
      if (encrypted) {
        final cipher =
            await AppCipher.fromPin(pin: '4321', salt: List.filled(16, 11));
        addTearDown(cipher.destroy);
        repo = EncryptedMemoryRepository(
          store: EncryptedJsonStore(cipher: cipher),
          plainRepository: plain,
          backend: DriftSecureEntityBackend(db),
        );
      }
      await repo.upsert(item);
      final sync = _Sync();
      final reminders = FakeReminderScheduler();
      final ctl =
          testContainer(memories: repo, sync: sync, reminders: reminders)
              .read(memoryItemsControllerProvider.notifier);
      await ctl.load();
      final before = ctl.items.single.toJson();
      final table = encrypted ? 'secure_entities' : 'memory_items';
      await db.customStatement("""
        CREATE TEMP TRIGGER reject_second BEFORE INSERT ON $table
        WHEN (SELECT count(*) FROM $table) = 2 BEGIN
          SELECT RAISE(ABORT, 'second copy rejected');
        END
      """);
      await expectLater(
          ctl.duplicateToDates(item, [next, later]),
          throwsA(predicate<Object>(
              (e) => e.toString().contains('second copy rejected'))));
      expect((await repo.loadAll()).single.toJson(), before);
      expect(ctl.items.single.toJson(), before);
      expect(sync.changes, 0);
      expect(reminders.scheduled, isEmpty);

      await db.customStatement('DROP TRIGGER reject_second');
      final copies = await ctl.duplicateToDates(item, [next, later]);
      expect(copies, hasLength(2));
      expect((await repo.loadAll()).map((e) => e.memoryDate),
          unorderedEquals([date, next, later]));
      expect(ctl.items, hasLength(3));
      expect(sync.changes, 1);
    });
  }

  for (final status in MemoryStatus.values) {
    test('Неудачное изменение статуса $status не меняет карточку', () async {
      final original = item.copyWith(status: status);
      final repo = _Refusing([original]);
      final notifications = FakeReminderScheduler();
      final sync = _Sync();
      final ctl =
          testContainer(memories: repo, sync: sync, reminders: notifications)
              .read(memoryItemsControllerProvider.notifier);
      for (final action in [
        if (status == MemoryStatus.archived)
          ctl.restore
        else ...[ctl.toggleDone, ctl.archive],
      ]) {
        await expectLater(action(item.id), throwsStateError);
        expect(ctl.items.single.status, status);
        expect(repo.items.single.status, status);
      }
      expect(notifications.scheduled, isEmpty);
      expect(notifications.cancelled, isEmpty);
      expect(sync.changes, 0);
    });
  }

  test('После сбоя локального удаления сохраняются исходная строка и вложение',
      () async {
    final saved = item.copyWith(imagePaths: ['original.jpg']);
    final repo = _Refusing([saved]);
    final media = TrackingMediaStorage();
    final scheduler = FakeReminderScheduler();
    final ctl =
        testContainer(memories: repo, media: media, reminders: scheduler)
            .read(memoryItemsControllerProvider.notifier);
    await expectLater(ctl.delete(saved.id), throwsStateError);
    expect(ctl.items.single, saved);
    expect(repo.items.single, saved);
    expect(media.deleted, isEmpty);
    expect(scheduler.cancelled, isEmpty);
    await expectLater(ctl.retireRow(saved.id), throwsStateError);
    expect(ctl.items.single, saved);
    await expectLater(
        ctl.removeMigratedRecurrenceCopies([saved.id]), throwsStateError);
    expect(ctl.items.single, saved);
  });

  test('После частичной замены читается фактическое содержимое базы', () async {
    final other = item.copyWith(id: 'other');
    final repo = _Refusing([item, other]);
    final ctl = testContainer(memories: repo)
        .read(memoryItemsControllerProvider.notifier);
    final latest = item.copyWith(body: 'успешная запись');
    await expectLater(ctl.replaceAll([latest]), throwsStateError);
    expect(repo.items, unorderedEquals([latest, other]));
    expect(ctl.items, unorderedEquals([latest, other]));
  });

  test('Откат пачки не затирает следующую правку той же записи', () async {
    final original = item.copyWith(id: 'second');
    final repo = _DelayedBatch([item, original]);
    final sync = _Sync();
    final ctl = testContainer(memories: repo, sync: sync)
        .read(memoryItemsControllerProvider.notifier);
    final first = ctl.addAll([
      item.copyWith(body: 'не сохранится'),
      original.copyWith(body: 'тоже не сохранится'),
      item.copyWith(id: 'new'),
    ]);
    await repo.started.future;
    final latest = item.copyWith(body: 'последняя правка');
    final nextWrite = ctl.update(latest);
    await Future<void>.delayed(Duration.zero);
    repo.proceed.complete();
    await expectLater(first, throwsStateError);
    await nextWrite;
    expect(ctl.items, unorderedEquals([latest, original]));
    expect(repo.items, unorderedEquals([latest, original]));
    expect(sync.changes, 1);
  });
}

class _Sync extends NoopSyncMutationObserver {
  int changes = 0;

  @override
  void memoryChanged() => changes++;
}

class _DelayedBatch extends FakeMemoryRepository {
  _DelayedBatch(super.items);

  final started = Completer<void>();
  final proceed = Completer<void>();

  @override
  Future<void> upsertAll(List<MemoryItem> incoming) async {
    started.complete();
    await proceed.future;
    throw StateError('write failed');
  }
}

class _Refusing extends FakeMemoryRepository {
  _Refusing(super.items);

  @override
  Future<void> delete(String id) async => throw StateError('delete failed');

  @override
  Future<void> deleteAll(List<String> ids) async =>
      throw StateError('delete failed');

  @override
  Future<void> upsert(MemoryItem item) async =>
      throw StateError('write failed');
}
