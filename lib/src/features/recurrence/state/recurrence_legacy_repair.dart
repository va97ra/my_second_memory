import 'package:ez_domain/ez_domain.dart';

import '../../memory_items/memory_items.dart';
import 'recurrence_exception_controller.dart';

/// То, что ремонту нужно от контроллера серий.
///
/// Интерфейс существует, чтобы связь была видна: ремонт читает и переписывает
/// то же состояние, что и обычные операции, и обязан ходить туда явно.
abstract interface class RecurrenceRepairHost {
  List<RecurrenceSeries> get series;

  void replaceSeries(List<RecurrenceSeries> value);

  RecurrenceSeries? findSeries(String id);

  DateTime sourceDateFor(MemoryItem item, [DateTime? fallback]);

  Future<void> finishClearingFrequency(String seriesId, DateTime now);

  /// Снимает отдельную строку, которую повторяющаяся запись держала рядом с
  /// серией, сохраняя её медиа и напоминание.
  Future<void> retireOriginRow(RecurrenceSeries series);

  /// Помечает вхождение удалённым: отметка заменяется, а не удаляется, иначе
  /// облачный tombstone переживёт её и убьёт следующее удаление.
  Future<void> writeDeletionMarker(
    MemoryItem item,
    DateTime sourceDate, {
    DateTime? deletedAt,
  });

  /// Убирает переопределения того же вхождения, записанные под чужой датой.
  Future<void> deleteMiskeyedOverrides(MemoryItem item, DateTime sourceDate);
}

/// Ремонт данных, написанных прошлыми сборками.
///
/// Каждый проход приводит уцелевшее старое представление вхождения к
/// единственному нынешнему: правка живёт в исключении на исходную дату, а
/// строк у вхождений нет вовсе. Проходы идут при каждой загрузке, потому что
/// старые данные могут приехать по синхронизации с устройства, которое ещё не
/// обновилось.
///
/// Когда таких устройств не останется, проходы станут вечными no-op и класс
/// удаляется целиком — он для того и отделён.
class RecurrenceLegacyRepair {
  RecurrenceLegacyRepair({
    required RecurrenceRepairHost host,
    required Future<void> Function(List<RecurrenceSeries>) saveSeries,
    required RecurrenceExceptionController exceptions,
    required MemoryItemsController memoryItems,
    required SyncMutationObserver sync,
  })  : _host = host,
        _saveSeries = saveSeries,
        _exceptions = exceptions,
        _memoryItems = memoryItems,
        _sync = sync;

  final RecurrenceRepairHost _host;
  final Future<void> Function(List<RecurrenceSeries>) _saveSeries;
  final RecurrenceExceptionController _exceptions;
  final MemoryItemsController _memoryItems;
  final SyncMutationObserver _sync;

  /// Полный набор проходов, выполняемый при загрузке.
  ///
  /// Сначала проверяем реальные удаления. Иначе при переносе старой
  /// копии уже удалённая правка получит защиту от удаления строки.
  /// Сами строки снимаем лишь после сохранения их содержимого.
  Future<void> runOnLoad() async {
    await _finishInterruptedClears();
    await _applyMemoryDeletionTombstones();
    await _migrateGeneratedCopies();
    await _applySkippedOccurrenceDeletes();
    await _restoreOriginOverrides();
    await _refreshStaleTemplatesFromOrigins();
    await _foldOriginRowsIntoSeries();
  }

  /// Снятие повтора сохраняет одиночную запись и отметку удаления серии с
  /// одним временем. Только эта пара позволяет закончить прерванное действие.
  Future<void> _finishInterruptedClears() async {
    if (_host.series.isEmpty || _memoryItems.items.isEmpty) return;
    final plain = {
      for (final row in _memoryItems.items)
        if (row.seriesId == null &&
            row.repeatRule == null &&
            !row.isGeneratedOccurrence)
          row.id: row,
    };
    Map<String, DateTime>? removed;
    for (final series in _host.series) {
      final row = plain[series.originItemId];
      if (row == null || row.updatedAt.isBefore(series.updatedAt)) continue;
      removed ??= await _sync.recurrenceSeriesDeletions();
      final at = removed[series.id];
      if (at != null && at.isAtSameMomentAs(row.updatedAt)) {
        await _host.finishClearingFrequency(series.id, row.updatedAt);
      }
    }
  }

  /// Повторное согласование после синхронизации: удаление могло приехать с
  /// другого устройства уже после загрузки.
  Future<void> reconcileOriginOverrides() async {
    await _applyMemoryDeletionTombstones();
    await _applySkippedOccurrenceDeletes();
  }

  Future<void> _refreshStaleTemplatesFromOrigins() async {
    if (_host.series.isEmpty || _memoryItems.items.isEmpty) return;
    final itemsById = {
      for (final item in _memoryItems.items) item.id: item,
    };
    final repaired = <RecurrenceSeries>[];
    var latestTimestamp = DateTime.now();
    for (final series in _host.series) {
      final origin = itemsById[series.originItemId];
      final template = series.template;
      final hasOriginOverride = _exceptions.exceptions.any(
        (exception) =>
            exception.seriesId == series.id &&
            (dateKey(exception.occurrenceDate) == dateKey(series.startDate) ||
                exception.item?.id == series.originItemId),
      );
      if (origin == null ||
          hasOriginOverride ||
          origin.seriesId != series.id ||
          origin.id != template.id ||
          origin.isGeneratedOccurrence ||
          !origin.updatedAt.isAfter(template.updatedAt) ||
          !_looksLikeIncompleteInitialSave(series, origin)) {
        continue;
      }
      if (!latestTimestamp.isAfter(series.updatedAt)) {
        latestTimestamp = series.updatedAt.add(const Duration(microseconds: 1));
      }
      if (!latestTimestamp.isAfter(origin.updatedAt)) {
        latestTimestamp = origin.updatedAt.add(const Duration(microseconds: 1));
      }
      repaired.add(
        series.copyWith(
          template: origin.copyWith(
            seriesId: series.id,
            repeatRule: series.frequency.name,
            isGeneratedOccurrence: false,
          ),
          updatedAt: latestTimestamp,
        ),
      );
      latestTimestamp = latestTimestamp.add(const Duration(microseconds: 1));
    }
    if (repaired.isEmpty) return;
    await _saveSeries(repaired);
    final replacements = {for (final series in repaired) series.id: series};
    _host.replaceSeries([
      for (final series in _host.series) replacements[series.id] ?? series,
    ]);
    _sync.recurrenceSeriesChanged();
  }

  bool _looksLikeIncompleteInitialSave(
    RecurrenceSeries series,
    MemoryItem origin,
  ) {
    final editDelay = origin.updatedAt.difference(series.createdAt);
    final template = series.template;
    if (template.updatedAt != series.createdAt ||
        origin.type != template.type ||
        origin.createdAt != template.createdAt ||
        dateKey(origin.memoryDate) != dateKey(template.memoryDate) ||
        dateKey(template.memoryDate) != dateKey(series.startDate) ||
        editDelay.isNegative ||
        editDelay > const Duration(minutes: 2)) {
      return false;
    }
    // The legacy autosave bug captured either a partially typed line or the
    // item before its type-specific metadata was filled. Restrict the repair
    // to those completion patterns so an arbitrary occurrence override is not
    // promoted to the whole series.
    final expandedText = _expandedDuringInitialSave(
          template.title,
          origin.title,
        ) ||
        _expandedDuringInitialSave(template.body, origin.body);
    final filledMissingMetadata = (template.amountMinor == null &&
            origin.amountMinor != null) ||
        (template.paymentCategory == null && origin.paymentCategory != null) ||
        (template.birthYear == null && origin.birthYear != null);
    return expandedText || filledMissingMetadata;
  }

  bool _expandedDuringInitialSave(String before, String after) {
    final partial = before.trim();
    final completed = after.trim();
    if (partial.isEmpty || partial == completed || completed.isEmpty) {
      return false;
    }
    // The affected legacy save captured the tail of a name (for example,
    // "Анаста" before a surname was prepended). A normal append such as
    // "Купить" -> "Купить молоко" must remain scoped to one occurrence.
    final wordCharacter = RegExp(r'[A-Za-zА-Яа-яЁё0-9]');
    var start = completed.indexOf(partial);
    while (start > 0) {
      final end = start + partial.length;
      final hasLeftBoundary =
          !wordCharacter.hasMatch(completed.substring(start - 1, start));
      final continuesWord = end < completed.length &&
          wordCharacter.hasMatch(completed.substring(end, end + 1));
      if (hasLeftBoundary && continuesWord) return true;
      start = completed.indexOf(partial, start + 1);
    }
    return false;
  }

  Future<void> _restoreOriginOverrides() async {
    if (_host.series.isEmpty || _exceptions.exceptions.isEmpty) return;
    final memoryDeletions = await _sync.memoryDeletions();
    for (final series in _host.series) {
      final canonicalId = recurrenceExceptionId(series.id, series.startDate);
      final related = [
        for (final exception in _exceptions.exceptions)
          if (exception.seriesId == series.id &&
              (exception.id == canonicalId ||
                  exception.item?.id == series.originItemId))
            exception,
      ];
      if (related.isEmpty) continue;
      var winner = related.first;
      for (final exception in related.skip(1)) {
        if (exception.updatedAt.isAfter(winner.updatedAt)) {
          winner = exception;
        }
      }
      if (winner.isSkipped || winner.item == null) {
        for (final exception in related) {
          if (exception.id != canonicalId) {
            await _exceptions.delete(series.id, exception.occurrenceDate);
          }
        }
        continue;
      }
      final item = winner.item!;
      if (item.id != series.originItemId) {
        continue;
      }
      // A recurrence marker can recover a partially written edit. A newer
      // marker is also allowed to recreate an intentionally re-added item,
      // while an equal/newer deletion remains authoritative.
      final deletedAt = memoryDeletions[item.id];
      if (!winner.survivesMemoryDeletion &&
          deletedAt != null &&
          !winner.updatedAt.isAfter(deletedAt) &&
          !item.updatedAt.isAfter(deletedAt)) {
        continue;
      }
      if (winner.id != canonicalId) {
        RecurrenceOccurrenceException? existingCanonical;
        for (final exception in related) {
          if (exception.id == canonicalId) {
            existingCanonical = exception;
            break;
          }
        }
        winner = RecurrenceOccurrenceException(
          id: canonicalId,
          seriesId: series.id,
          occurrenceDate: dateOnly(series.startDate),
          kind: RecurrenceOccurrenceExceptionKind.modified,
          item: item,
          survivesMemoryDeletion: winner.survivesMemoryDeletion,
          createdAt: existingCanonical?.createdAt ?? winner.createdAt,
          updatedAt: winner.updatedAt,
        );
        // Write the canonical copy first. A retry may briefly see two markers,
        // but an interruption can never discard the newest user edit.
        await _exceptions.upsert(winner);
      }
      await _host.deleteMiskeyedOverrides(item, dateOnly(series.startDate));
    }
  }

  /// Облако сравнивает время до расшифровки. Без новой метки изменение
  /// защиты от удаления оставалось бы только на одном устройстве.
  DateTime _overrideTime(DateTime edited, RecurrenceOccurrenceException? old) {
    if (old == null || edited.isAfter(old.updatedAt)) return edited;
    return old.updatedAt.add(const Duration(microseconds: 1));
  }

  /// При снятии старой строки её дата и содержимое конкурируют с правкой
  /// того же вхождения. Дата создания автоматической копии не является
  /// временем правки. При равенстве сохраняем уже записанное исключение.
  RecurrenceOccurrenceException? _overrideForRow(
    RecurrenceSeries series,
    DateTime sourceDate,
    MemoryItem row,
    RecurrenceOccurrenceException? marker,
    DateTime? deletedAt,
  ) {
    final moved = dateKey(row.memoryDate) != dateKey(sourceDate);
    final changed = moved ||
        !isUntouchedGeneratedOccurrence(
            row, occurrenceFromSeries(series, sourceDate));
    // Старые версии оставляли пустой пропуск в исходный день переноса.
    // У настоящего удаления есть ID или отдельная отметка удаления строки.
    final deleted = deletedAt != null && !row.updatedAt.isAfter(deletedAt);
    final moveSkip =
        moved && !deleted && marker?.isSkipped == true && marker?.item == null;
    final older = marker != null &&
        !moveSkip &&
        (!row.updatedAt.isAfter(marker.updatedAt) ||
            marker.item?.updatedAt.isAfter(row.updatedAt) == true ||
            (marker.isSkipped && deleted));
    if (!changed || older) {
      if (marker == null || marker.isSkipped || marker.survivesMemoryDeletion) {
        return null;
      }
      return marker.copyWith(
        survivesMemoryDeletion: true,
        updatedAt:
            _overrideTime(marker.item?.updatedAt ?? marker.updatedAt, marker),
      );
    }
    return RecurrenceOccurrenceException(
      id: recurrenceExceptionId(series.id, sourceDate),
      seriesId: series.id,
      occurrenceDate: dateOnly(sourceDate),
      kind: RecurrenceOccurrenceExceptionKind.modified,
      item: row.copyWith(
        seriesId: series.id,
        repeatRule: series.frequency.name,
        isGeneratedOccurrence: true,
      ),
      survivesMemoryDeletion: true,
      createdAt: marker?.createdAt ?? row.createdAt,
      updatedAt: _overrideTime(row.updatedAt, marker),
    );
  }

  /// Правка первой даты не должна изменять всю серию.
  Future<void> _foldOriginRowsIntoSeries() async {
    if (_host.series.isEmpty || _memoryItems.items.isEmpty) return;
    final rowsById = {for (final item in _memoryItems.items) item.id: item};
    final markers = {
      for (final entry in _exceptions.exceptions) entry.id: entry
    };
    final overrides = <RecurrenceOccurrenceException>[];
    Map<String, DateTime>? deletions;
    for (final series in _host.series) {
      final row = rowsById[series.originItemId];
      if (row == null || row.seriesId != series.id) continue;
      final startDate = dateOnly(series.startDate);
      final marker = markers[recurrenceExceptionId(series.id, startDate)];
      if (marker?.isSkipped == true) {
        deletions ??= await _sync.memoryDeletions();
      }
      final entry =
          _overrideForRow(series, startDate, row, marker, deletions?[row.id]);
      if (entry != null) overrides.add(entry);
    }
    // Write the overrides before dropping the rows they came from.
    await _exceptions.upsertAll(overrides);
    for (final series in _host.series) {
      final row = rowsById[series.originItemId];
      if (row == null) continue;
      // При включении повтора возможен обрыв после записи шаблона.
      // Совпадения ID мало, чтобы удалить отдельную запись или чужую серию.
      if (row.seriesId != series.id &&
          (row.seriesId != null ||
              !row.updatedAt.isBefore(series.updatedAt) ||
              dateKey(row.memoryDate) != dateKey(series.startDate) ||
              !isUntouchedGeneratedOccurrence(row, series.template))) {
        continue;
      }
      await _host.retireOriginRow(series);
    }
  }

  Future<void> _applyMemoryDeletionTombstones() async {
    final memoryDeletions = await _sync.memoryDeletions();
    // A tombstone on the origin id only means its standalone row was
    // retired when the record became recurring. Deleting the first
    // occurrence writes an explicit skip marker like any other.
    if (_exceptions.exceptions.isEmpty) return;
    for (final exception in [..._exceptions.exceptions]) {
      final item = exception.item;
      if (item == null) continue;
      final deletedAt = memoryDeletions[item.id];
      if (deletedAt == null) continue;
      if (!exception.isSkipped && exception.survivesMemoryDeletion) continue;
      if (!exception.isSkipped &&
          (exception.updatedAt.isAfter(deletedAt) ||
              item.updatedAt.isAfter(deletedAt))) {
        continue;
      }
      final sourceDate = _host.sourceDateFor(item, exception.occurrenceDate);
      final canonicalId = recurrenceExceptionId(exception.seriesId, sourceDate);
      // Снятие автокопии создаёт собственную дату удаления строки.
      // Не продлеваем ей уже записанное удаление вхождения: иначе
      // не пройдёт более свежая правка с другого устройства.
      if (exception.id == canonicalId && exception.isSkipped) {
        continue;
      }
      await _host.writeDeletionMarker(item, sourceDate, deletedAt: deletedAt);
      await _host.deleteMiskeyedOverrides(item, sourceDate);
    }
  }

  Future<void> _applySkippedOccurrenceDeletes() async {
    if (_exceptions.exceptions.isEmpty || _memoryItems.items.isEmpty) return;
    final memoryDeletions = await _sync.memoryDeletions();
    final occurrenceIndex = RecurrenceOccurrenceIndex(
      series: _host.series,
      exceptions: _exceptions.exceptions,
    );
    for (final exception in [..._exceptions.exceptions]) {
      if (!exception.isSkipped) continue;
      for (final item in [..._memoryItems.items]) {
        if (item.seriesId != exception.seriesId ||
            dateKey(_host.sourceDateFor(item)) !=
                dateKey(exception.occurrenceDate)) {
          continue;
        }
        final deletedAt = memoryDeletions[item.id];
        final deletionWins =
            deletedAt != null && !item.updatedAt.isAfter(deletedAt);
        final explicitlyDeleted = exception.item?.id == item.id;
        final isUnmoved =
            dateKey(item.memoryDate) == dateKey(exception.occurrenceDate);
        if (!explicitlyDeleted && !isUnmoved && !deletionWins) continue;
        // A row materialized from the series only caches the projection, so
        // its launch timestamp must never outrank the deletion marker.
        final isCachedProjection = occurrenceIndex.isMaterializedProjection(
          item,
          exception.occurrenceDate,
        );
        if (!deletionWins &&
            !isCachedProjection &&
            item.updatedAt.isAfter(exception.updatedAt)) {
          continue;
        }
        await _memoryItems.delete(item.id);
      }
    }
  }

  Future<void> _migrateGeneratedCopies() async {
    final today = dateOnly(DateTime.now());
    final memoryDeletions = await _sync.memoryDeletions();
    // Every materialized occurrence is legacy now, past ones included: an
    // edited one becomes its exception, an untouched one goes back to being a
    // plain projection.
    final legacy = [
      for (final item in _memoryItems.items)
        if (item.isGeneratedOccurrence) item,
    ];
    if (legacy.isEmpty) return;
    final migrated = <RecurrenceOccurrenceException>[];
    final migratedIds = <String>{};
    final existingExceptions = {
      for (final exception in _exceptions.exceptions) exception.id: exception,
    };
    for (final item in legacy) {
      final seriesId = item.seriesId;
      final series = seriesId == null ? null : _host.findSeries(seriesId);
      if (series != null) {
        final sourceDate = occurrenceDateFromId(series.id, item.id);
        if (sourceDate == null || !isOccurrenceDate(series, sourceDate)) {
          continue;
        }
        final id = recurrenceExceptionId(series.id, sourceDate);
        final existing = existingExceptions[id];
        final deletedAt = memoryDeletions[item.id];
        // Пометка под другой датой с тем же ID тоже может означать удаление.
        final skippedElsewhere = _exceptions.exceptions.any((other) =>
            other.id != id &&
            other.seriesId == series.id &&
            other.isSkipped &&
            (other.item?.id == item.id ||
                (deletedAt != null &&
                    !item.updatedAt.isAfter(deletedAt) &&
                    existing?.survivesMemoryDeletion != true &&
                    dateKey(other.occurrenceDate) ==
                        dateKey(item.memoryDate))));
        if (!skippedElsewhere) {
          final entry =
              _overrideForRow(series, sourceDate, item, existing, deletedAt);
          if (entry != null) migrated.add(entry);
        }
        migratedIds.add(item.id);
      }
    }
    if (migratedIds.isEmpty) return;
    // Persist user changes before deleting legacy copies. A retry can safely
    // deduplicate both representations, while the opposite order can lose an
    // edited occurrence if the exception write fails.
    await _exceptions.upsertAll(migrated);
    await _memoryItems.removeMigratedRecurrenceCopies(migratedIds);
    final reset = [
      for (final series in _host.series)
        series.copyWith(
          historyThrough: today,
        ),
    ];
    await _saveSeries(reset);
    _host.replaceSeries(reset);
  }
}
