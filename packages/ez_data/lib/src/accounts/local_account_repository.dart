import 'package:ez_domain/ez_domain.dart';

import '../storage/local_entity_list_store.dart';
import 'account_list_format.dart';
import 'account_repository.dart';

class LocalAccountRepository implements AccountRepository {
  const LocalAccountRepository();

  static const _store = LocalEntityListStore(accountListFormat);

  @override
  Future<List<AccountItem>> loadAccounts() => _store.loadAll();

  @override
  Future<void> saveAccounts(List<AccountItem> accounts) =>
      _store.saveAll(accounts);
}
