import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_diary_operations.dart';

import 'package:ez_domain/ez_domain.dart';
import 'package:ez_data/ez_data.dart';
import '../../sync/sync.dart';
import 'recurrence_providers.dart';

class RecurrenceExceptionController
    extends Notifier<List<RecurrenceOccurrenceException>> {
  late RecurrenceExceptionRepository _repository;
  late SyncMutationObserver _sync;
  late Future<void> _loadFuture;

  @override
  List<RecurrenceOccurrenceException> build() {
    _repository = ref.watch(recurrenceExceptionRepositoryProvider);
    _sync = ref.watch(syncMutationObserverProvider);
    _loadFuture = _load(ref);
    return const [];
  }

  Future<void> load() => _loadFuture;

  /// Отметки, лежащие в хранилище прямо сейчас.
  List<RecurrenceOccurrenceException> get exceptions => state;

  Future<void> _load(Ref source) async {
    final exceptions = await _repository.loadAll();
    if (source.mounted) state = exceptions;
  }

  Future<void> upsert(RecurrenceOccurrenceException exception) async {
    await ref.inSameDiary(_loadFuture);
    await ref.writeDiary(() => _repository.upsert(exception));
    state = _replace(exception);
    _sync.recurrenceExceptionsChanged();
  }

  Future<void> upsertAll(
    List<RecurrenceOccurrenceException> exceptions,
  ) async {
    if (exceptions.isEmpty) return;
    await ref.inSameDiary(_loadFuture);
    await ref.writeDiary(() => _repository.upsertAll(exceptions));
    final replacements = {for (final item in exceptions) item.id: item};
    state = [
      for (final item in state) replacements.remove(item.id) ?? item,
      ...replacements.values,
    ];
    _sync.recurrenceExceptionsChanged();
  }

  Future<void> skip(String seriesId, DateTime occurrenceDate) async {
    await ref.inSameDiary(_loadFuture);
    final exception =
        await ref.writeDiary(() => _repository.skip(seriesId, occurrenceDate));
    state = _replace(exception);
    _sync.recurrenceExceptionsChanged();
  }

  Future<void> delete(String seriesId, DateTime occurrenceDate) async {
    await ref.inSameDiary(_loadFuture);
    final id = recurrenceExceptionId(seriesId, occurrenceDate);
    final deletedAt = DateTime.now();
    // Persist the cloud tombstone before the local delete so an interruption
    // cannot resurrect the exception on the next synchronization.
    await ref.inSameDiary(_sync.recurrenceExceptionDeleted(id, deletedAt));
    await ref.writeDiary(() => _repository.delete(seriesId, occurrenceDate));
    state = [
      for (final item in state)
        if (item.id != id) item
    ];
  }

  Future<void> deleteSeries(String seriesId) async {
    await ref.inSameDiary(_loadFuture);
    final deletedIds = [
      for (final item in state)
        if (item.seriesId == seriesId) item.id,
    ];
    final deletedAt = DateTime.now();
    for (final id in deletedIds) {
      await ref.inSameDiary(_sync.recurrenceExceptionDeleted(id, deletedAt));
    }
    await ref.writeDiary(() => _repository.deleteSeries(seriesId));
    state = [
      for (final item in state)
        if (item.seriesId != seriesId) item,
    ];
  }

  Future<void> replaceAll(
    List<RecurrenceOccurrenceException> exceptions,
  ) async {
    await ref.inSameDiary(_loadFuture);
    await ref.writeDiary(() => _repository.replaceAll(exceptions));
    state = exceptions;
  }

  Future<void> replaceAllFromSync(
    List<RecurrenceOccurrenceException> exceptions, {
    required List<RecurrenceOccurrenceException> baseline,
  }) async {
    await ref.inSameDiary(_loadFuture);
    final merged = mergeSyncedEntities(
      incoming: exceptions,
      current: state,
      baseline: baseline,
      idOf: (item) => item.id,
      updatedAtOf: (item) => item.updatedAt,
    );
    await ref.writeDiary(() => _repository.replaceAll(merged));
    state = merged;
  }

  List<RecurrenceOccurrenceException> _replace(
    RecurrenceOccurrenceException value,
  ) =>
      [
        for (final item in state)
          if (item.id == value.id) value else item,
        if (!state.any((item) => item.id == value.id)) value,
      ];
}
