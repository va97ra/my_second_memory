import '../security/encrypted_entity_list_store.dart';
import '../security/encrypted_json_store.dart';
import '../storage/entity_list_format.dart';
import 'legacy_memory.dart';
import '../security/secure_entity_backend.dart';
import '../security/secure_entity_codec.dart';
import 'package:ez_domain/ez_domain.dart';
import 'memory_repository.dart';

class EncryptedMemoryRepository implements MemoryRepository {
  const EncryptedMemoryRepository({
    required this.store,
    required this.plainRepository,
    this.backend,
  });

  static const storageKey = 'encrypted_memory_items_v1';
  static const entityKind = 'memory_item';

  final EncryptedJsonStore store;
  final MemoryRepository plainRepository;
  final SecureEntityBackend? backend;

  SecureEntityCodec get _codec => SecureEntityCodec(store.cipher);

  static final _format = EntityListFormat<MemoryItem>(
    plainKey: LegacyMemory.key,
    encryptedKey: storageKey,
    entityKind: entityKind,
    idOf: (value) => value.id,
    toJson: (value) => value.toJson(),
    fromJson: MemoryItem.fromJson,
  );

  EncryptedEntityListStore<MemoryItem> get _list => EncryptedEntityListStore(
        format: _format,
        store: store,
        backend: backend,
        loadPlain: plainRepository.loadAll,
        savePlain: plainRepository.replaceAll,
      );

  @override
  Future<List<MemoryItem>> loadAll() async {
    final items = await _list.loadAll();
    if (backend != null) await LegacyMemory.protectRemainder(store, items);
    return items;
  }

  @override
  Future<void> replaceAll(List<MemoryItem> items) => _list.saveAll(items);

  @override
  Future<void> upsert(MemoryItem item) async {
    final backend = this.backend;
    if (backend != null) {
      final record = await _codec.encode(item.id, item.toJson());
      await backend.upsertSecureEntity(
        kind: entityKind,
        rowKey: record.rowKey,
        lookupKey: record.lookupKey,
        encryptedPayload: record.encryptedPayload,
      );
      return;
    }
    final items = await loadAll();
    await replaceAll([
      for (final existing in items)
        if (existing.id == item.id) item else existing,
      if (!items.any((existing) => existing.id == item.id)) item,
    ]);
  }

  @override
  Future<void> upsertAll(List<MemoryItem> items) async {
    if (items.isEmpty) return;
    final backend = this.backend;
    if (backend != null) {
      final records = <SecureEntityRecord>[];
      for (var offset = 0; offset < items.length; offset += 32) {
        final end = offset + 32 < items.length ? offset + 32 : items.length;
        records.addAll(await Future.wait([
          for (final item in items.sublist(offset, end))
            _codec.encode(item.id, item.toJson()),
        ]));
        await Future<void>.delayed(Duration.zero);
      }
      await backend.upsertSecureEntities(entityKind, records);
      return;
    }
    final itemsById = {
      for (final item in await loadAll()) item.id: item,
      for (final item in items) item.id: item,
    };
    await replaceAll(itemsById.values.toList());
  }

  @override
  Future<void> delete(String id) => deleteAll([id]);

  @override
  Future<void> deleteAll(List<String> ids) async {
    if (ids.isEmpty) return;
    final backend = this.backend;
    if (backend != null) {
      for (final id in ids) {
        await backend.deleteSecureEntity(
          entityKind,
          await _codec.lookupKey(id),
        );
      }
      return;
    }
    final removed = ids.toSet();
    await replaceAll([
      for (final item in await loadAll())
        if (!removed.contains(item.id)) item,
    ]);
  }

  @override
  Future<void> close() async {}
}
