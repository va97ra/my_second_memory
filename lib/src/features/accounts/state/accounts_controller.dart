import 'package:ez_core/ez_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ez_data/ez_data.dart';
import '../../security/security.dart';
import 'package:ez_domain/ez_domain.dart';
import '../../sync/sync.dart';
import '../../../app/local_storage_scope_provider.dart';

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  final session = ref.watch(securitySessionProvider);
  final cipher = session.cipher;
  const plainRepository = LocalAccountRepository();
  if (session.hasPin && cipher != null) {
    return EncryptedAccountRepository(
      store: EncryptedJsonStore(cipher: cipher),
      plainRepository: plainRepository,
      backend: ref.watch(localStorageScopeProvider).secureEntityBackend,
    );
  }
  return plainRepository;
});

final accountsControllerProvider =
    NotifierProvider<AccountsController, List<AccountItem>>(
  AccountsController.new,
);

final accountsLoadProvider = FutureProvider<void>((ref) {
  return ref.watch(accountsControllerProvider.notifier).load();
});

/// Один аккаунт по идентификатору: правка другого его карточку не трогает.
final accountByIdProvider = Provider.family<AccountItem?, String>((ref, id) {
  return ref.watch(
    accountsControllerProvider.select((accounts) {
      for (final account in accounts) {
        if (account.id == id) return account;
      }
      return null;
    }),
  );
});

class AccountsController extends Notifier<List<AccountItem>> {
  late AccountRepository _repository;
  late SyncMutationObserver _sync;
  late Future<void> _loadFuture;
  final _writes = SequentialTaskQueue();

  @override
  List<AccountItem> build() {
    _repository = ref.watch(accountRepositoryProvider);
    _sync = ref.watch(syncMutationObserverProvider);
    _loadFuture = _load();
    return const [];
  }

  Future<void> load() => _loadFuture;

  Future<void> _load() async {
    final accounts = await _repository.loadAccounts();
    if (ref.mounted) state = _sort(accounts);
  }

  Future<void> add(AccountItem account) async {
    await _loadFuture;
    state = _sort([...state, account.copyWith(updatedAt: DateTime.now())]);
    await _persist();
    _sync.accountsChanged();
  }

  Future<void> update(AccountItem account) async {
    await _loadFuture;
    final updated = account.copyWith(updatedAt: DateTime.now());
    state = _sort([
      for (final existing in state)
        if (existing.id == account.id) updated else existing,
    ]);
    await _persist();
    _sync.accountsChanged();
  }

  Future<void> delete(String id) async {
    await _loadFuture;
    final deletedAt = DateTime.now();
    await _sync.accountDeleted(id, deletedAt);
    state = [
      for (final account in state)
        if (account.id != id) account,
    ];
    await _persist();
  }

  Future<void> _persist() {
    final snapshot = state;
    return _writes.add(() => _repository.saveAccounts(snapshot));
  }

  Future<void> replaceAll(List<AccountItem> accounts) async {
    await _loadFuture;
    state = _sort(accounts);
    await _persist();
  }

  Future<void> replaceAllFromSync(
    List<AccountItem> accounts, {
    required List<AccountItem> baseline,
  }) async {
    await _loadFuture;
    state = _sort(mergeSyncedEntities(
      incoming: accounts,
      current: state,
      baseline: baseline,
      idOf: (account) => account.id,
      updatedAtOf: (account) => account.updatedAt,
    ));
    await _persist();
  }

  List<AccountItem> _sort(List<AccountItem> accounts) {
    return [...accounts]..sort((a, b) {
        return a.serviceName.toLowerCase().compareTo(
              b.serviceName.toLowerCase(),
            );
      });
  }
}
