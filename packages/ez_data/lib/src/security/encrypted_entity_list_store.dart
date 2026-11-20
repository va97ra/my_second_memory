import '../storage/entity_list_format.dart';
import 'encrypted_json_store.dart';
import 'secure_entity_backend.dart';
import 'secure_entity_codec.dart';

/// Список вещей под PIN.
///
/// С построчным хранилищем ([backend]) каждая вещь лежит своей
/// зашифрованной строкой. При первом чтении сюда переезжает то, что лежало
/// раньше: зашифрованный список целиком из прежних версий или открытый
/// список. Переезд проверяется перечитыванием, и только потом старое
/// стирается.
class EncryptedEntityListStore<T> {
  const EncryptedEntityListStore({
    required this.format,
    required this.store,
    this.loadPlain,
    this.savePlain,
    this.backend,
  });

  final EntityListFormat<T> format;
  final EncryptedJsonStore store;

  /// Открытое хранилище того же вида: отсюда данные переезжают под PIN.
  final Future<List<T>> Function()? loadPlain;
  final Future<void> Function(List<T> items)? savePlain;
  final SecureEntityBackend? backend;

  Future<List<T>> loadAll() async {
    if (backend case final secureBackend?) {
      var rows = await secureBackend.loadSecureEntities(format.entityKind);
      if (rows.isEmpty) {
        final items = await _loadLegacyOrPlain();
        await _replaceRows(items);
        rows = await secureBackend.loadSecureEntities(format.entityKind);
        final verified = await _decodeRows(rows);
        if (verified.length != items.length) {
          throw StateError(
            'Encrypted ${format.entityKind} migration verification failed',
          );
        }
        await store.remove(format.encryptedKey);
        await savePlain?.call(const []);
        return verified;
      }
      return _decodeRows(rows);
    }
    if (!await store.contains(format.encryptedKey)) {
      final load = loadPlain;
      if (load == null) return const [];
      final items = await load();
      await saveAll(items);
      await savePlain?.call(const []);
      return items;
    }
    return format.decodeList(await store.readList(format.encryptedKey));
  }

  Future<void> saveAll(List<T> items) async {
    if (backend != null) return _replaceRows(items);
    await store.writeList(format.encryptedKey, format.encodeList(items));
  }

  SecureEntityCodec get _codec => SecureEntityCodec(store.cipher);

  Future<List<T>> _loadLegacyOrPlain() async {
    if (await store.contains(format.encryptedKey)) {
      return format.decodeList(await store.readList(format.encryptedKey));
    }
    return loadPlain?.call() ?? Future.value(const []);
  }

  Future<List<T>> _decodeRows(List<SecureEntityRecord> rows) async {
    final items = <T>[];
    for (final row in rows) {
      items.add(format.fromJson(await _codec.decode(row)));
    }
    return items;
  }

  Future<void> _replaceRows(List<T> items) async {
    final records = <SecureEntityRecord>[];
    for (final item in items) {
      records.add(await _codec.encode(format.idOf(item), format.toJson(item)));
    }
    await backend!.replaceSecureEntities(format.entityKind, records);
  }
}
