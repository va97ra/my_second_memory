import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_diary_operations.dart';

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
  ref.watch(accountRepositoryProvider);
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

  @override
  List<AccountItem> build() {
    _repository = ref.watch(accountRepositoryProvider);
    _sync = ref.watch(syncMutationObserverProvider);
    _loadFuture = _load(ref);
    return const [];
  }

  Future<void> load() => _loadFuture;

  Future<void> _load(Ref source) async {
    final accounts = await _repository.loadAccounts();
    if (source.mounted) state = _sort(accounts);
  }

  Future<void> add(AccountItem account) async {
    await ref.inSameDiary(_loadFuture);
    await _persist(() {
      if (state.any((row) => row.id == account.id)) {
        throw StateError('Account already exists');
      }
      return _sort([...state, account.copyWith(updatedAt: DateTime.now())]);
    }, notify: true);
  }

  Future<void> update(AccountItem account) async {
    await ref.inSameDiary(_loadFuture);
    await _persist(() {
      if (!state.any((row) => row.id == account.id)) {
        throw StateError('Account no longer exists');
      }
      final updated = account.copyWith(updatedAt: DateTime.now());
      return _sort([
        for (final existing in state)
          if (existing.id == account.id) updated else existing
      ]);
    }, notify: true);
  }

  Future<void> delete(String id) async {
    await ref.inSameDiary(_loadFuture);
    final deletedAt = DateTime.now();
    await ref.inSameDiary(_sync.accountDeleted(id, deletedAt));
    await _persist(() => [
          for (final account in state)
            if (account.id != id) account,
        ]);
  }

  Future<void> _persist(List<AccountItem> Function() change,
          {bool notify = false}) =>
      ref.commitDiary<List<AccountItem>>(
        change: change,
        save: _repository.saveAccounts,
        reload: () async => _sort(await _repository.loadAccounts()),
        publish: (saved) => state = saved,
        onSaved: notify ? _sync.accountsChanged : null,
      );

  Future<void> replaceAll(List<AccountItem> accounts) async {
    await ref.inSameDiary(_loadFuture);
    await _persist(() => _sort(accounts));
  }

  Future<void> replaceAllFromSync(
    List<AccountItem> accounts, {
    required List<AccountItem> baseline,
  }) async {
    await ref.inSameDiary(_loadFuture);
    await _persist(() => _sort(mergeSyncedEntities(
          incoming: accounts,
          current: state,
          baseline: baseline,
          idOf: (account) => account.id,
          updatedAtOf: (account) => account.updatedAt,
        )));
  }

  List<AccountItem> _sort(List<AccountItem> accounts) {
    return [...accounts]..sort((a, b) {
        return a.serviceName.toLowerCase().compareTo(
              b.serviceName.toLowerCase(),
            );
      });
  }
}
