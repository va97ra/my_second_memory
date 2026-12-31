import '../security/encrypted_json_store.dart';
import '../security/secure_entity_backend.dart';
import '../security/secure_entity_codec.dart';
import 'package:ez_domain/ez_domain.dart';
import 'recurrence_exception_repository.dart';
import 'local_recurrence_exception_repository.dart';
import '../security/encrypted_entity_list_store.dart';
import '../storage/entity_list_format.dart';

class EncryptedRecurrenceExceptionRepository
    implements RecurrenceExceptionRepository {
  const EncryptedRecurrenceExceptionRepository({
    required this.store,
    required this.plainRepository,
    this.backend,
  });

  static const storageKey = 'encrypted_recurrence_exceptions_v1';
  static const entityKind = 'recurrence_exception';

  final EncryptedJsonStore store;
  final RecurrenceExceptionRepository plainRepository;
  final SecureEntityBackend? backend;

  SecureEntityCodec get _codec => SecureEntityCodec(store.cipher);

  static final _format = EntityListFormat<RecurrenceOccurrenceException>(
    plainKey: LocalRecurrenceExceptionRepository.storageKey,
    encryptedKey: storageKey,
    entityKind: entityKind,
    idOf: (value) => value.id,
    toJson: (value) => value.toJson(),
    fromJson: RecurrenceOccurrenceException.fromJson,
  );

  EncryptedEntityListStore<RecurrenceOccurrenceException> get _list =>
      EncryptedEntityListStore(
        format: _format,
        store: store,
        loadPlain: plainRepository.loadAll,
        savePlain: plainRepository.replaceAll,
        backend: backend,
      );

  @override
  Future<List<RecurrenceOccurrenceException>> loadAll() => _list.loadAll();

  @override
  Future<void> upsert(RecurrenceOccurrenceException exception) async {
    final secureBackend = backend;
    if (secureBackend != null) {
      final record = await _codec.encode(exception.id, exception.toJson());
      await secureBackend.upsertSecureEntity(
        kind: entityKind,
        rowKey: record.rowKey,
        lookupKey: record.lookupKey,
        encryptedPayload: record.encryptedPayload,
      );
      return;
    }
    final all = {for (final item in await loadAll()) item.id: item};
    all[exception.id] = exception;
    await replaceAll(all.values.toList());
  }

  @override
  Future<void> upsertAll(
    List<RecurrenceOccurrenceException> exceptions,
  ) async {
    if (exceptions.isEmpty) return;
    final secureBackend = backend;
    if (secureBackend != null) {
      final records = await Future.wait([
        for (final item in exceptions) _codec.encode(item.id, item.toJson()),
      ]);
      await secureBackend.upsertSecureEntities(entityKind, records);
      return;
    }
    final all = {for (final item in await loadAll()) item.id: item};
    for (final exception in exceptions) {
      all[exception.id] = exception;
    }
    await replaceAll(all.values.toList());
  }

  @override
  Future<RecurrenceOccurrenceException> skip(
    String seriesId,
    DateTime occurrenceDate,
  ) async {
    final now = DateTime.now();
    final date = DateTime(
      occurrenceDate.year,
      occurrenceDate.month,
      occurrenceDate.day,
    );
    final exception = RecurrenceOccurrenceException(
      id: recurrenceExceptionId(seriesId, date),
      seriesId: seriesId,
      occurrenceDate: date,
      kind: RecurrenceOccurrenceExceptionKind.skipped,
      createdAt: now,
      updatedAt: now,
    );
    await upsert(exception);
    return exception;
  }

  @override
  Future<void> delete(String seriesId, DateTime occurrenceDate) async {
    final id = recurrenceExceptionId(seriesId, occurrenceDate);
    final secureBackend = backend;
    if (secureBackend != null) {
      await secureBackend.deleteSecureEntity(
        entityKind,
        await _codec.lookupKey(id),
      );
      return;
    }
    await replaceAll([
      for (final item in await loadAll())
        if (item.id != id) item,
    ]);
  }

  @override
  Future<void> deleteSeries(String seriesId) async {
    final all = await loadAll();
    await replaceAll([
      for (final item in all)
        if (item.seriesId != seriesId) item,
    ]);
  }

  @override
  Future<void> replaceAll(List<RecurrenceOccurrenceException> items) =>
      _list.saveAll(items);

  @override
  Future<void> close() async {}
}
