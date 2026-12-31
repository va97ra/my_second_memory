import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_diary_operations.dart';

import 'package:ez_data/ez_data.dart';
import '../../security/security.dart';
import 'package:ez_domain/ez_domain.dart';
import '../../sync/sync.dart';
import '../../../app/local_storage_scope_provider.dart';
import '../../../shared/state/media_cleanup.dart';
import '../../../shared/state/media_cleanup_provider.dart';
import '../../../shared/state/notification_providers.dart';
import 'memory_copies.dart';
import 'memory_reminders.dart';

final plainMemoryRepositoryProvider = Provider<MemoryRepository>((ref) {
  return ref.watch(localStorageScopeProvider).memoryRepository;
});

final memoryRepositoryProvider = Provider<MemoryRepository>((ref) {
  final session = ref.watch(securitySessionProvider);
  final plainRepository = ref.watch(plainMemoryRepositoryProvider);
  final backend = ref.watch(localStorageScopeProvider).secureEntityBackend;
  final cipher = session.cipher;
  if (session.hasPin && cipher != null) {
    return EncryptedMemoryRepository(
      store: EncryptedJsonStore(cipher: cipher),
      plainRepository: plainRepository,
      backend: backend,
    );
  }
  return plainRepository;
});

final memoryItemsControllerProvider =
    NotifierProvider<MemoryItemsController, List<MemoryItem>>(
  MemoryItemsController.new,
);

final memoryItemsLoadProvider = FutureProvider<void>((ref) {
  ref.watch(memoryRepositoryProvider);
  return ref.watch(memoryItemsControllerProvider.notifier).load();
});

class MemoryItemsController extends Notifier<List<MemoryItem>> {
  late MemoryRepository _repository;
  late MemoryReminders _reminders;
  late SyncMutationObserver _sync;
  late Future<void> _loadFuture;

  @override
  List<MemoryItem> build() {
    _repository = ref.watch(memoryRepositoryProvider);
    _reminders = MemoryReminders(ref.watch(notificationServiceProvider));
    _sync = ref.watch(syncMutationObserverProvider);
    _loadFuture = _load(ref);
    return const [];
  }

  Future<void> load() => _loadFuture;

  /// Уборка берётся в момент удаления, а не при сборке: она сама читает
  /// записи, серии и правки дат, и подписка на неё замкнула бы круг.
  MediaCleanup get _media => ref.read(mediaCleanupProvider);

  Future<void> _load(Ref source) async {
    final items = await _repository.loadAll();
    if (!source.mounted) return;
    state = _sort(items);
    unawaited(_reminders.reconcile(state));
  }

  /// Записи, лежащие в хранилище прямо сейчас.
  ///
  /// Вхождение повтора обычно проецируется и строки не имеет, поэтому тем,
  /// кто сохраняет правку, нужно уметь отличить одно от другого.
  List<MemoryItem> get items => state;

  Future<void> add(MemoryItem item) async {
    await ref.inSameDiary(_loadFuture);
    await ref.inSameDiary(_saveItems([item]));
    if (wantsReminder(item)) unawaited(_reminders.schedule(item));
  }

  Future<void> _saveItems(List<MemoryItem> changes) async {
    final changed = {for (final item in changes) item.id: item};
    state = _sort({
      for (final item in state) item.id: item,
      ...changed,
    }.values.toList());
    await _write(
        changed.keys,
        (repository) => changed.length == 1
            ? repository.upsert(changed.values.single)
            : repository.upsertAll(changed.values.toList()));
    _sync.memoryChanged();
  }

  /// В очереди ещё до следующей записи узнаём, что реально сохранилось.
  /// Не затираем более поздние правки, уже показанные в интерфейсе.
  Future<void> _write(
    Iterable<String> ids,
    Future<void> Function(MemoryRepository) write,
  ) {
    final source = ref;
    final repository = _repository;
    final pending = state;
    return source.inSameDiary(source.writeDiary(
      () => write(repository),
      recover: () async {
        final stored = await repository.loadAll();
        if (!source.mounted) return;
        final expected = {for (final row in pending) row.id: row};
        final current = {for (final row in state) row.id: row};
        final restore = {
          for (final id in ids)
            if (identical(current[id], expected[id])) id,
        };
        if (restore.isNotEmpty) {
          state = _sort([
            for (final row in state)
              if (!restore.contains(row.id)) row,
            for (final row in stored)
              if (restore.contains(row.id)) row,
          ]);
        }
      },
    ));
  }

  Future<void> addAll(List<MemoryItem> items) async {
    if (items.isEmpty) return;
    await ref.inSameDiary(_loadFuture);
    await _saveBatch(items);
  }

  Future<void> _saveBatch(List<MemoryItem> items) async {
    await ref.inSameDiary(_saveItems(items));
    unawaited(_reminders.scheduleAll(items));
  }

  Future<void> update(MemoryItem item) async {
    await ref.inSameDiary(_loadFuture);
    final previous = _findById(item.id);
    await ref.inSameDiary(_saveItems([item]));
    if (previous != null) {
      await _media.afterUpdate(previous: previous, current: item);
    }
    if (wantsReminder(item)) {
      unawaited(_reminders.schedule(item));
    } else if (previous?.remindAt != null) {
      unawaited(_reminders.cancel(item.id));
    }
  }

  Future<void> archive(String id) =>
      _setStatus(id, (_) => MemoryStatus.archived);

  Future<void> restore(String id) => _setStatus(id, (_) => MemoryStatus.active);

  Future<void> toggleDone(String id) => _setStatus(
        id,
        (item) => item.isDone ? MemoryStatus.active : MemoryStatus.done,
      );

  Future<void> _setStatus(
    String id,
    MemoryStatus Function(MemoryItem) nextStatus,
  ) async {
    await ref.inSameDiary(_loadFuture);
    final item = _findById(id);
    if (item == null) return;
    final updated = item.copyWith(
      status: nextStatus(item),
      updatedAt: DateTime.now(),
    );
    await ref.inSameDiary(_saveItems([updated]));
    if (wantsReminder(updated)) {
      unawaited(_reminders.schedule(updated));
    } else {
      unawaited(_reminders.cancel(id));
    }
  }

  Future<void> delete(String id) async {
    await ref.inSameDiary(_loadFuture);
    final deletedAt = DateTime.now();
    final removed = _findById(id);
    // Persist the cloud deletion before removing the local row. If the app is
    // interrupted between these writes, the next sync can still finish the
    // deletion instead of downloading the stale cloud copy again.
    await ref.inSameDiary(_sync.memoryDeleted(id, deletedAt));
    state = [
      for (final item in state)
        if (item.id != id) item,
    ];
    await _write([id], (repository) => repository.delete(id));
    if (removed != null) {
      await _media.release(removed.mediaReferences);
    }
    unawaited(_reminders.cancel(id));
  }

  /// Removes a row whose content another representation has taken over.
  /// Unlike [delete] this keeps the media and the reminder: the record still
  /// exists, only where it is stored has changed. Deleting the media here
  /// would strip photos that the new owner still points at.
  Future<void> retireRow(String id) async {
    await ref.inSameDiary(_loadFuture);
    if (!state.any((item) => item.id == id)) return;
    await ref.inSameDiary(_sync.memoryDeleted(id, DateTime.now()));
    state = [
      for (final item in state)
        if (item.id != id) item,
    ];
    await _write([id], (repository) => repository.delete(id));
    unawaited(_reminders.cancel(id));
  }

  Future<List<MemoryItem>> duplicateToDates(
    MemoryItem source,
    Iterable<DateTime> dates,
  ) async {
    await ref.inSameDiary(_loadFuture);
    final created = memoryCopies(
      source,
      dates,
      existingIds: state.map((item) => item.id),
      now: DateTime.now(),
    );
    if (created.isNotEmpty) await _saveBatch(created);
    return created;
  }

  Future<void> replaceAll(List<MemoryItem> items) async {
    await ref.inSameDiary(_loadFuture);
    await _persistReplacement(
        await ref.inSameDiary(_withoutDeletedItems(items)));
  }

  Future<void> replaceAllFromSync(
    List<MemoryItem> items, {
    required List<MemoryItem> baseline,
  }) async {
    await ref.inSameDiary(_loadFuture);
    await _persistReplacement(mergeSyncedEntities(
      incoming: await ref.inSameDiary(_withoutDeletedItems(items)),
      current: state,
      baseline: baseline,
      idOf: (item) => item.id,
      updatedAtOf: (item) => item.updatedAt,
    ));
  }

  Future<List<MemoryItem>> _withoutDeletedItems(
    Iterable<MemoryItem> items,
  ) async {
    // Отметки читаются одним разом: каждое чтение разбирает весь список, и
    // по разу на запись это тысячи разборов на одно слияние.
    final deletions = await _sync.memoryDeletions();
    return items.where((item) {
      final deletedAt = deletions[item.id];
      return deletedAt == null || item.updatedAt.isAfter(deletedAt);
    }).toList();
  }

  /// Только разница. Видимое состояние меняется вместе с постановкой
  /// записи в очередь, чтобы следующая правка видела актуальную версию.
  Future<void> _persistReplacement(List<MemoryItem> items) async {
    final next = _sort(items);
    final changes = listChanges(
      before: state,
      after: next,
      idOf: (item) => item.id,
      toJson: (item) => item.toJson(),
    );
    state = next;
    await _write([
      for (final item in changes.upserts) item.id,
      ...changes.removedIds,
    ], (repository) async {
      await repository.upsertAll(changes.upserts);
      await repository.deleteAll(changes.removedIds);
    });
    unawaited(_reminders.reconcile(state));
  }

  /// Removes legacy generated rows after their user edits have been migrated
  /// to recurrence exceptions. Media stays intact because an exception may be
  /// its only remaining owner, while sync still receives deletion tombstones.
  Future<void> removeMigratedRecurrenceCopies(Iterable<String> ids) async {
    await ref.inSameDiary(_loadFuture);
    final requested = ids.toSet();
    final removedIds = {
      for (final item in state)
        if (requested.contains(item.id)) item.id,
    };
    if (removedIds.isEmpty) return;
    final deletedAt = DateTime.now();
    for (final id in removedIds) {
      await ref.inSameDiary(_sync.memoryDeleted(id, deletedAt));
    }
    state = _sort([
      for (final item in state)
        if (!removedIds.contains(item.id)) item,
    ]);
    await _write(
        removedIds, (repository) => repository.deleteAll([...removedIds]));
    for (final id in removedIds) {
      unawaited(_reminders.cancel(id));
    }
    unawaited(_reminders.reconcile(state));
  }

  MemoryItem? _findById(String id) {
    for (final item in state) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  List<MemoryItem> _sort(List<MemoryItem> items) {
    return [...items]..sort((a, b) {
        final byDate = a.memoryDate.compareTo(b.memoryDate);
        if (byDate != 0) {
          return byDate;
        }
        return b.priority.compareTo(a.priority);
      });
  }
}
