import 'package:ez_domain/ez_domain.dart';

import '../security/encrypted_entity_list_store.dart';
import '../security/encrypted_json_store.dart';
import '../storage/entity_list_format.dart';
import 'local_finance_repository.dart';
import '../security/secure_entity_backend.dart';
import '../security/secure_entity_codec.dart';
import 'finance_journal_list.dart';
import 'finance_repository.dart';

class EncryptedFinanceRepository implements FinanceRepository {
  const EncryptedFinanceRepository({
    required this.store,
    this.plainRepository,
    this.backend,
  });

  static const storageKey = 'encrypted_finance_entries_v1';
  static const entityKind = 'finance_entry';

  final EncryptedJsonStore store;
  final FinanceRepository? plainRepository;
  final SecureEntityBackend? backend;

  static final _format = EntityListFormat<FinanceEntry>(
    plainKey: LocalFinanceRepository.storageKey,
    encryptedKey: storageKey,
    entityKind: entityKind,
    idOf: (value) => value.id,
    toJson: (value) => value.toJson(),
    fromJson: FinanceEntry.fromJson,
  );

  EncryptedEntityListStore<FinanceEntry> get _list => EncryptedEntityListStore(
        format: _format,
        store: store,
        backend: backend,
        loadPlain: plainRepository?.loadAll,
        savePlain: plainRepository?.replaceAll,
      );

  @override
  Future<List<FinanceEntry>> loadAll() => _list.loadAll();

  @override
  Future<void> replaceAll(List<FinanceEntry> entries) => _list.saveAll(entries);

  @override
  Future<void> upsertAll(List<FinanceEntry> entries) async {
    if (entries.isEmpty) return;
    if (backend case final secureBackend?) {
      await secureBackend.upsertSecureEntities(entityKind, [
        for (final entry in entries)
          await _codec.encode(entry.id, entry.toJson()),
      ]);
      return;
    }
    await replaceAll(upsertedEntries(await loadAll(), entries));
  }

  @override
  Future<void> deleteAll(List<String> ids) async {
    if (ids.isEmpty) return;
    if (backend case final secureBackend?) {
      for (final id in ids) {
        await secureBackend.deleteSecureEntity(
          entityKind,
          await _codec.lookupKey(id),
        );
      }
      return;
    }
    await replaceAll(withoutEntries(await loadAll(), ids));
  }

  SecureEntityCodec get _codec => SecureEntityCodec(store.cipher);
}
