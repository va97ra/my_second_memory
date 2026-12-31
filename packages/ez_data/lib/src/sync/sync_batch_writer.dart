import 'dart:math' as math;

import 'package:ez_domain/ez_domain.dart';

import 'cloud_snapshot.dart';
import 'sync_remote_store.dart';

/// Один вызов apply_sync_changes — одна транзакция и один таймаут.
/// После обрыва следующая сверка найдёт только недоставленные изменения.
class SyncBatchWriter {
  const SyncBatchWriter(this.remote, this.cloud, this.checkSession);

  static const batchSize = 200;
  final SyncRemoteStore remote;
  final CloudSnapshot cloud;
  final void Function()? checkSession;

  Future<void> send(List<SyncRemoteEntity> changes) async {
    for (var start = 0; start < changes.length; start += batchSize) {
      final end = math.min(start + batchSize, changes.length);
      await _apply(changes.sublist(start, end));
    }
  }

  /// Операция и её привязка попадают в одну транзакцию, даже на границе
  /// пачек. Отказ по сети никогда не превращается в частичную отправку.
  Future<void> sendLinked(
    List<(SyncRemoteEntity, SyncRemoteEntity)> pairs,
  ) async {
    const count = batchSize ~/ 2;
    for (var start = 0; start < pairs.length; start += count) {
      final end = math.min(start + count, pairs.length);
      try {
        await _apply([
          for (final (entry, link) in pairs.getRange(start, end)) ...[
            entry,
            link
          ],
        ]);
      } on UnsupportedSyncKind {
        // Только явный отказ старой схемы по CHECK. Сами операции содержат
        // budgetId. После миграции догрузим индекс и сообщим об успехе.
        await send([for (final pair in pairs.skip(start)) pair.$1]);
        rethrow;
      }
    }
  }

  Future<void> _apply(List<SyncRemoteEntity> batch) async {
    checkSession?.call();
    await remote.applyEntities(batch);
    cloud.recordSent(batch);
  }
}
