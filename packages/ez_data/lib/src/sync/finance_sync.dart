import 'dart:convert';

import 'package:cryptography/dart.dart';
import 'package:ez_domain/ez_domain.dart';

import '../database/sqlite_time_details.dart';
import '../security/app_cipher.dart';
import 'encrypted_entity_sync_engine.dart';
import 'sync_local_store.dart';
import 'sync_remote_store.dart';

/// В дневнике лимит помнит только операция. В облаке 1.2.x при правке
/// заменяет весь её слепок, выбрасывая неизвестные поля. Поэтому вместе с
/// лимитами передаём производный зашифрованный индекс привязок. Старая
/// версия пропускает этот вид и не может стереть ссылку при смене суммы.
///
/// Индекс нужен только для старого слепка. В новом поле присутствует всегда:
/// явный null снимает связь даже после прерванной отправки индекса.
class FinanceSync {
  FinanceSync({
    required this.remote,
    required this.cipher,
    required this.tombstones,
    required List<SyncRemoteEntity> rows,
  }) {
    for (final row in rows) {
      switch (row.kind) {
        case SyncEntityKind.financeEntry:
          _entries.add(row);
        case SyncEntityKind.financeBudget:
          if (_isLink(row.entityId)) {
            _links[row.entityId] = row;
          } else {
            _budgets.add(row);
          }
        default:
          break;
      }
    }
  }

  final SyncRemoteStore remote;
  final AppCipher cipher;
  final SyncTombstoneStore tombstones;
  final _entries = <SyncRemoteEntity>[];
  final _budgets = <SyncRemoteEntity>[];
  final _links = <String, SyncRemoteEntity>{};

  // Приложение создаёт лимиты с ID budget-…, а операции с непрозрачным
  // ID. У Postgres ограничение 200 символов, в том числе для импортных ID.
  static const _prefix = 'entry-link/';
  static bool _isLink(String id) => id.startsWith(_prefix);

  static String _linkId(String id) {
    if (id.length <= 200 - _prefix.length - 2) return '${_prefix}i/$id';
    final hash = const DartSha256().hashSync(utf8.encode(id));
    return '${_prefix}h/${base64Url.encode(hash.bytes)}';
  }

  Future<EntitySyncOutcome<FinanceEntry>> mergeEntries(
    List<FinanceEntry> items,
    Future<void> Function(List<FinanceEntry>) replace,
  ) {
    final localLinks = {
      for (final entry in items)
        if (entry.budgetId != null) entry.id: entry,
    };
    return EncryptedEntitySyncEngine<FinanceEntry>(
      remote: remote,
      cipher: cipher,
      tombstones: tombstones,
      kind: SyncEntityKind.financeEntry,
      idOf: (entry) => entry.id,
      updatedAtOf: (entry) => entry.updatedAt,
      toJson: (entry) => {...entry.toJson(), 'budgetId': entry.budgetId},
      fromJson: (json) => _readEntry(json, localLinks),
      // У старой копии нет поля лимита. У другой копии, наоборот, могла
      // остаться ссылка, которую к этому времени в облаке уже сняли.
      needsRefreshAtSameTime: (entry) {
        if (_links.isEmpty) return false;
        final link = _links[_linkId(entry.id)];
        return link != null && link.isDeleted == (entry.budgetId != null);
      },
      withCanonicalUpdatedAt: (entry, updatedAt) =>
          entry.copyWith(updatedAt: updatedAt),
    ).merge(
      localItems: items,
      remoteEntities: _entries,
      replaceLocal: replace,
    );
  }

  Future<FinanceEntry> _readEntry(
    Map<String, Object?> json,
    Map<String, FinanceEntry> localLinks,
  ) async {
    if (!json.containsKey('budgetId')) {
      final id = json['id'] as String;
      final link = _links[_linkId(id)];
      if (link == null) {
        // Прервалась самая первая отправка ссылки, затем пришла правка
        // 1.2.x. На исходном устройстве привязка ещё есть.
        final local = localLinks[id];
        if (local != null) {
          _restoreLink(json, local.createdAt, local.budgetId!);
        }
      } else if (!link.isDeleted) {
        final payload = link.encryptedPayload;
        if (payload == null) throw const FormatException('Missing budget link');
        final data = jsonDecode(await cipher.decryptString(payload))
            as Map<String, Object?>;
        if (data['entryId'] != id || data['budgetId'] is! String) {
          throw const FormatException('Invalid budget link');
        }
        _restoreLink(json, DateTime.parse(data['createdAt'] as String),
            data['budgetId'] as String);
      }
    }
    return FinanceEntry.fromJson(json);
  }

  static void _restoreLink(
    Map<String, Object?> json,
    DateTime original,
    String budgetId,
  ) {
    final created = DateTime.parse(json['createdAt'] as String);
    // До схемы 15 SQLite сохраняла целые секунды. Восстанавливаем точное
    // время из индекса только при таком усечении. Две разные дробные
    // отметки относятся к разным операциям, даже в пределах одной секунды.
    if (!created.isAtSameMomentAs(original)) {
      if (!SqliteTimeDetails.isLegacyTime(created, original)) return;
      json['createdAt'] = original.toIso8601String();
    }
    json['budgetId'] = budgetId;
  }

  Future<EntitySyncOutcome<FinanceBudget>> mergeBudgets(
    List<FinanceBudget> items,
    Future<void> Function(List<FinanceBudget>) replace,
  ) {
    if (items.any((budget) => _isLink(budget.id))) {
      throw const FormatException('Reserved budget identifier');
    }
    return EncryptedEntitySyncEngine<FinanceBudget>(
      remote: remote,
      cipher: cipher,
      tombstones: tombstones,
      kind: SyncEntityKind.financeBudget,
      idOf: (budget) => budget.id,
      updatedAtOf: (budget) => budget.updatedAt,
      toJson: (budget) => budget.toJson(),
      fromJson: FinanceBudget.fromJson,
      withCanonicalUpdatedAt: (budget, updatedAt) =>
          budget.copyWith(updatedAt: updatedAt),
    ).merge(
      localItems: items,
      remoteEntities: _budgets,
      replaceLocal: replace,
    );
  }

  /// Сверяем со слепком каждый прогон, чтобы повторить только недоставленные
  /// ссылки и не зависеть от того, отправилась ли уже операция.
  Future<FinanceUpload> prepareUpload(
    EntitySyncOutcome<FinanceEntry> outcome,
  ) async {
    final changes = <SyncRemoteEntity>[];
    for (final entry in outcome.merged) {
      if (entry.budgetId == null && _links.isEmpty) continue;
      final id = _linkId(entry.id);
      final current = _links[id];
      if (current != null && !entry.updatedAt.isAfter(current.updatedAt)) {
        continue;
      }
      if (entry.budgetId == null) {
        if (current != null && !current.isDeleted) {
          changes.add(_removed(id, entry.updatedAt));
        }
        continue;
      }
      changes.add(SyncRemoteEntity(
        kind: SyncEntityKind.financeBudget,
        entityId: id,
        updatedAt: entry.updatedAt,
        encryptedPayload: await cipher.encryptString(jsonEncode({
          'entryId': entry.id,
          'createdAt': entry.createdAt.toIso8601String(),
          'budgetId': entry.budgetId,
        })),
      ));
    }

    if (_links.isNotEmpty) {
      final live = {for (final entry in outcome.merged) entry.id};
      final removed = <String, DateTime>{
        for (final row in [..._entries, ...outcome.changesToUpload])
          if (row.isDeleted && !live.contains(row.entityId))
            row.entityId: row.deletedAt!,
      };
      for (final row in removed.entries) {
        final id = _linkId(row.key);
        final link = _links[id];
        if (link != null &&
            !link.isDeleted &&
            !row.value.isBefore(link.updatedAt)) {
          changes.add(_removed(id, row.value));
        }
      }
    }
    final links = {for (final link in changes) link.entityId: link};
    final ordinary = <SyncRemoteEntity>[];
    final paired = <(SyncRemoteEntity, SyncRemoteEntity)>[];
    for (final entry in outcome.changesToUpload) {
      final link = links.remove(_linkId(entry.entityId));
      if (link == null) {
        ordinary.add(entry);
      } else {
        paired.add((entry, link));
      }
    }
    return FinanceUpload(ordinary, paired, links.values.toList());
  }

  static SyncRemoteEntity _removed(String id, DateTime at) => SyncRemoteEntity(
        kind: SyncEntityKind.financeBudget,
        entityId: id,
        updatedAt: at,
        deletedAt: at,
      );
}

class FinanceUpload {
  const FinanceUpload(this.ordinary, this.paired, this.indexOnly);

  final List<SyncRemoteEntity> ordinary;
  final List<(SyncRemoteEntity, SyncRemoteEntity)> paired;
  final List<SyncRemoteEntity> indexOnly;
}
