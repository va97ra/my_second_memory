import '../storage/entity_list_format.dart';
import '../storage/record_equality.dart';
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
    final secure = backend;
    if (secure != null) {
      final rows = await secure.loadSecureEntities(format.entityKind);
      if (rows.isNotEmpty) {
        final verified = await _decodeRows(rows);
        // Программа могла закрыться после записи строк и до удаления списка.
        if (await store.contains(format.encryptedKey)) {
          _verify(await _readLegacy(), verified);
          await store.remove(format.encryptedKey);
        }
        return verified;
      }
    }

    final legacy = await store.contains(format.encryptedKey);
    if (secure == null && legacy) return _readLegacy();
    final plain = await loadPlain?.call() ?? const [];
    final items = legacy ? await _readLegacy() : plain;
    // Открытые строки нельзя стереть только из-за наличия старого ключа.
    if (legacy && plain.isNotEmpty) _verify(plain, items);
    var verified = items;
    if (items.isNotEmpty) {
      if (secure == null) {
        await saveAll(items);
        _verify(items, await _readLegacy());
      } else {
        await secure.transaction(() async {
          // Параллельное чтение могло уже выполнить перенос.
          var rows = await secure.loadSecureEntities(format.entityKind);
          if (rows.isEmpty) {
            await _replaceRows(items);
            rows = await secure.loadSecureEntities(format.entityKind);
          }
          verified = await _decodeRows(rows);
          _verify(items, verified);
        });
      }
    }
    if (secure != null && legacy) await store.remove(format.encryptedKey);
    if (plain.isNotEmpty) await savePlain?.call(const []);
    return verified;
  }

  void _verify(List<T> expected, List<T> actual) {
    if (!sameJsonRows(format.encodeList(expected), format.encodeList(actual))) {
      throw StateError(
          'Encrypted ${format.entityKind} migration verification failed');
    }
  }

  Future<void> saveAll(List<T> items) async {
    if (backend != null) return _replaceRows(items);
    await store.writeList(format.encryptedKey, format.encodeList(items));
  }

  SecureEntityCodec get _codec => SecureEntityCodec(store.cipher);

  Future<List<T>> _readLegacy() async =>
      format.decodeList(await store.readList(format.encryptedKey));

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
