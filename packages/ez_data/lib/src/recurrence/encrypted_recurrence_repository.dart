import '../security/encrypted_json_store.dart';
import '../security/secure_entity_backend.dart';
import '../security/secure_entity_codec.dart';
import 'package:ez_domain/ez_domain.dart';
import 'recurrence_repository.dart';
import 'local_recurrence_repository.dart';
import '../security/encrypted_entity_list_store.dart';
import '../storage/entity_list_format.dart';

class EncryptedRecurrenceRepository implements RecurrenceRepository {
  const EncryptedRecurrenceRepository({
    required this.store,
    required this.plainRepository,
    this.backend,
  });

  static const storageKey = 'encrypted_recurrence_series_v1';
  static const entityKind = 'recurrence_series';

  final EncryptedJsonStore store;
  final RecurrenceRepository plainRepository;
  final SecureEntityBackend? backend;

  SecureEntityCodec get _codec => SecureEntityCodec(store.cipher);

  static final _format = EntityListFormat<RecurrenceSeries>(
    plainKey: LocalRecurrenceRepository.storageKey,
    encryptedKey: storageKey,
    entityKind: entityKind,
    idOf: (value) => value.id,
    toJson: (value) => value.toJson(),
    fromJson: RecurrenceSeries.fromJson,
  );

  EncryptedEntityListStore<RecurrenceSeries> get _list =>
      EncryptedEntityListStore(
        format: _format,
        store: store,
        loadPlain: plainRepository.loadAll,
        savePlain: plainRepository.replaceAll,
        backend: backend,
      );

  @override
  Future<List<RecurrenceSeries>> loadAll() => _list.loadAll();

  @override
  Future<void> upsert(RecurrenceSeries series) async {
    if (backend != null) {
      final record = await _codec.encode(series.id, series.toJson());
      await backend!.upsertSecureEntity(
        kind: entityKind,
        rowKey: record.rowKey,
        lookupKey: record.lookupKey,
        encryptedPayload: record.encryptedPayload,
      );
      return;
    }
    final all = await loadAll();
    await replaceAll([
      for (final item in all)
        if (item.id == series.id) series else item,
      if (!all.any((item) => item.id == series.id)) series,
    ]);
  }

  @override
  Future<void> upsertAll(List<RecurrenceSeries> series) async {
    if (series.isEmpty) return;
    final secureBackend = backend;
    if (secureBackend != null) {
      final records = await Future.wait([
        for (final item in series) _codec.encode(item.id, item.toJson()),
      ]);
      await secureBackend.upsertSecureEntities(entityKind, records);
      return;
    }
    final byId = {
      for (final item in await loadAll()) item.id: item,
      for (final item in series) item.id: item,
    };
    await replaceAll(byId.values.toList());
  }

  @override
  Future<void> delete(String id) async {
    if (backend != null) {
      await backend!.deleteSecureEntity(entityKind, await _codec.lookupKey(id));
      return;
    }
    await replaceAll([
      for (final item in await loadAll())
        if (item.id != id) item,
    ]);
  }

  @override
  Future<void> replaceAll(List<RecurrenceSeries> items) => _list.saveAll(items);

  @override
  Future<void> close() async {}
}
