import 'dart:async';

import 'package:ez_core/ez_core.dart';
import 'package:flutter/foundation.dart';

import 'error_journal_entry.dart';
import 'error_journal_web.dart' if (dart.library.io) 'error_journal_io.dart';

export 'error_journal_entry.dart' show ErrorArea, JournalBuild, ProcessFailure;

/// Локальный журнал. Запись, очистка старого формата и экспорт идут
/// по одной очереди. Копии дневника и синхронизация журнал не читают.
class ErrorJournal {
  ErrorJournal({String? directory, this.maxBytes = 256 * 1024})
      : assert(maxBytes > 0),
        _storage = JournalStorage(directory, fileName);

  static const fileName = 'error_journal.log';
  final int maxBytes;
  final JournalStorage _storage;
  final _queue = SequentialTaskQueue();
  JournalBuild? build;
  String? _current;

  void capture(ErrorArea area, Object error, StackTrace? stack) {
    unawaited(record(error, stack, area: area));
  }

  Future<void> record(Object error, StackTrace? stack,
      {DateTime? at, ErrorArea area = ErrorArea.platform}) {
    final when = at ?? DateTime.now();
    return _queue.add(() async {
      try {
        final text = await _load();
        final entry = errorJournalEntry(error, stack, when, area, build);
        if (error is ProcessFailure && text.contains(entry)) return;
        if (text.length + entry.length > maxBytes) {
          final recent = newestEntries(text + entry, maxBytes);
          await _storage.write(recent, append: false);
          _current = recent;
        } else {
          await _storage.write(entry, append: true);
          _current = text + entry;
        }
      } on Object {
        // Сам журнал не должен прерывать работу или писать ошибку в себя.
        _current = null;
        if (kDebugMode) debugPrint('Error journal is unavailable');
      }
    });
  }

  /// Не изменяет результат операции. Ошибку продолжает обрабатывать
  /// владелец данных, даже если запись диагностики недоступна.
  Future<T> observe<T>(ErrorArea area, Future<T> Function() operation) async {
    try {
      return await operation();
    } on Object catch (error, stack) {
      capture(area, error, stack);
      rethrow;
    }
  }

  Future<String> read() => _queue.add(_load);

  Future<String> _load() async {
    final cached = _current;
    if (cached != null) return cached;
    final source = await _storage.read(maxBytes + 1);
    final clean = newestEntries(safeJournal(source), maxBytes);
    if (source != clean) await _storage.write(clean, append: false);
    return _current = clean;
  }
}
