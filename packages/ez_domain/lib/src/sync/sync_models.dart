enum SyncEntityKind {
  memoryItem('memory_item'),
  shiftSchedule('shift_schedule'),
  account('account'),
  recurrenceSeries('recurrence_series'),
  recurrenceException('recurrence_exception'),
  financeEntry('finance_entry'),
  toolCalculation('tool_calculation'),
  shoppingList('shopping_list'),
  shoppingHiddenTemplate('shopping_hidden_template'),
  financeBudget('finance_budget');

  const SyncEntityKind(this.storageName);

  final String storageName;

  /// Вид по имени в облаке; `null` — вид, которого эта сборка не знает.
  ///
  /// Такую строку выложила более новая сборка на другом устройстве. Она не
  /// ошибка и не должна обрывать прогон: её просто нечем читать.
  static SyncEntityKind? fromStorageName(String value) {
    for (final kind in values) {
      if (kind.storageName == value) return kind;
    }
    return null;
  }
}

class SyncVaultProfile {
  const SyncVaultProfile({
    required this.salt,
    required this.wrappedKey,
    required this.keyVerifier,
  });

  final String salt;
  final String wrappedKey;
  final String keyVerifier;
}

class SyncRemoteEntity {
  const SyncRemoteEntity({
    required this.kind,
    required this.entityId,
    required this.updatedAt,
    this.encryptedPayload,
    this.deletedAt,
    this.revision = 0,
  });

  final SyncEntityKind kind;
  final String entityId;
  final String? encryptedPayload;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final int revision;

  bool get isDeleted => deletedAt != null;

  Map<String, Object?> toRpcJson() => {
        'entity_kind': kind.storageName,
        'entity_id': entityId,
        'encrypted_payload': encryptedPayload,
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'deleted_at': deletedAt?.toUtc().toIso8601String(),
      };

  factory SyncRemoteEntity.fromJson(Map<String, Object?> json) {
    final storageName = json['entity_kind'] as String;
    final kind = SyncEntityKind.fromStorageName(storageName);
    if (kind == null) {
      throw FormatException('Unknown sync entity kind', storageName);
    }
    return SyncRemoteEntity(
      kind: kind,
      entityId: json['entity_id'] as String,
      encryptedPayload: json['encrypted_payload'] as String?,
      updatedAt: DateTime.parse(json['updated_at'] as String).toLocal(),
      deletedAt: json['deleted_at'] == null
          ? null
          : DateTime.parse(json['deleted_at'] as String).toLocal(),
      revision: (json['revision'] as num?)?.toInt() ?? 0,
    );
  }
}

class SyncRunResult {
  const SyncRunResult({
    required this.downloaded,
    required this.uploaded,
    required this.deleted,
    this.mediaDownloaded = 0,
    this.mediaUploaded = 0,
    this.mediaFailed = 0,
    this.mediaMissing = 0,
  });

  final int downloaded;
  final int uploaded;
  final int deleted;

  /// Вложения считаются отдельно от записей: это разные единицы, и сложить их
  /// в один счётчик значит показать человеку число, которое ничего не значит.
  final int mediaDownloaded;
  final int mediaUploaded;

  /// Сколько файлов не доехало. Один сорвавшийся снимок не должен ронять весь
  /// прогон, но и молчать о нём нельзя: на следующем прогоне попробуем снова,
  /// а пока это видно в итоге.
  final int mediaFailed;

  /// Сколько файлов, на которые ссылаются записи, нет ни здесь, ни в облаке.
  /// Так бывает, пока другое устройство не дозалило снимок к уже приехавшей
  /// записи, — или снимок потерян. Пока такие есть, вложения сверяются на
  /// каждом прогоне.
  final int mediaMissing;
}
