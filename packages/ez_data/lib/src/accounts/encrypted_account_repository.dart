import 'package:ez_domain/ez_domain.dart';

import '../security/encrypted_entity_list_store.dart';
import '../security/encrypted_json_store.dart';
import '../security/secure_entity_backend.dart';
import 'account_list_format.dart';
import 'account_repository.dart';

class EncryptedAccountRepository implements AccountRepository {
  const EncryptedAccountRepository({
    required this.store,
    this.plainRepository,
    this.backend,
  });

  static final storageKey = accountListFormat.encryptedKey;
  static final entityKind = accountListFormat.entityKind;

  final EncryptedJsonStore store;
  final AccountRepository? plainRepository;
  final SecureEntityBackend? backend;

  EncryptedEntityListStore<AccountItem> get _list => EncryptedEntityListStore(
        format: accountListFormat,
        store: store,
        loadPlain: plainRepository?.loadAccounts,
        savePlain: plainRepository?.saveAccounts,
        backend: backend,
      );

  @override
  Future<List<AccountItem>> loadAccounts() => _list.loadAll();

  @override
  Future<void> saveAccounts(List<AccountItem> accounts) =>
      _list.saveAll(accounts);
}
