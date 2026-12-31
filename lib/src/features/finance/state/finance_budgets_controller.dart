import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_diary_operations.dart';

import '../../../app/local_storage_scope_provider.dart';
import '../../security/security.dart';
import '../../sync/sync.dart';

final financeBudgetRepositoryProvider =
    Provider<FinanceBudgetRepository>((ref) {
  final session = ref.watch(securitySessionProvider);
  final cipher = session.cipher;
  const plainRepository = LocalFinanceBudgetRepository();
  if (session.hasPin && cipher != null) {
    return EncryptedFinanceBudgetRepository(
      store: EncryptedJsonStore(cipher: cipher),
      plainRepository: plainRepository,
      backend: ref.watch(localStorageScopeProvider).secureEntityBackend,
    );
  }
  return plainRepository;
});

final financeBudgetsControllerProvider =
    NotifierProvider<FinanceBudgetsController, List<FinanceBudget>>(
  FinanceBudgetsController.new,
);

/// Лимиты прочитаны из хранилища: до этого пустой список — ещё не ответ.
final financeBudgetsLoadProvider = FutureProvider<void>((ref) {
  ref.watch(financeBudgetRepositoryProvider);
  return ref.watch(financeBudgetsControllerProvider.notifier).load();
});

/// Лимиты всех валют, новые сверху.
class FinanceBudgetsController extends Notifier<List<FinanceBudget>> {
  late FinanceBudgetRepository _repository;
  late SyncMutationObserver _sync;
  late Future<void> _loadFuture;

  @override
  List<FinanceBudget> build() {
    _repository = ref.watch(financeBudgetRepositoryProvider);
    _sync = ref.watch(syncMutationObserverProvider);
    _loadFuture = _load(ref);
    return const [];
  }

  Future<void> load() => _loadFuture;

  Future<void> _load(Ref source) async {
    final budgets = await _repository.loadBudgets();
    if (source.mounted) state = _sorted(budgets);
  }

  /// Заводит лимит или переписывает лимит с тем же идентификатором.
  Future<void> save(FinanceBudget budget) async {
    await ref.inSameDiary(_loadFuture);
    await _persist(
        () => _sorted([
              for (final current in state)
                if (current.id != budget.id) current,
              budget,
            ]),
        notify: true);
  }

  /// Удаляет лимит. Операции остаются в журнале, какими были.
  Future<void> delete(String id) async {
    await ref.inSameDiary(_loadFuture);
    await ref.inSameDiary(_sync.financeBudgetDeleted(id, DateTime.now()));
    await _persist(() => [
          for (final budget in state)
            if (budget.id != id) budget,
        ]);
  }

  Future<void> replaceAllFromSync(
    List<FinanceBudget> budgets, {
    required List<FinanceBudget> baseline,
  }) async {
    await ref.inSameDiary(_loadFuture);
    await _persist(() => _sorted(mergeSyncedEntities(
          incoming: budgets,
          current: state,
          baseline: baseline,
          idOf: (budget) => budget.id,
          updatedAtOf: (budget) => budget.updatedAt,
        )));
  }

  Future<void> _persist(List<FinanceBudget> Function() change,
          {bool notify = false}) =>
      ref.commitDiary<List<FinanceBudget>>(
        change: change,
        save: _repository.saveBudgets,
        reload: () async => _sorted(await _repository.loadBudgets()),
        publish: (saved) => state = saved,
        onSaved: notify ? _sync.financeBudgetsChanged : null,
      );

  List<FinanceBudget> _sorted(List<FinanceBudget> budgets) => [...budgets]
    ..sort((left, right) => right.createdAt.compareTo(left.createdAt));
}
