import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_diary_operations.dart';

import '../../../app/local_storage_scope_provider.dart';
import '../../finance/finance.dart';
import '../../security/security.dart';
import '../../sync/sync.dart';

final shoppingListRepositoryProvider = Provider<ShoppingListRepository>((ref) {
  final session = ref.watch(securitySessionProvider);
  final cipher = session.cipher;
  const plainRepository = LocalShoppingListRepository();
  if (session.hasPin && cipher != null) {
    return EncryptedShoppingListRepository(
      store: EncryptedJsonStore(cipher: cipher),
      plainRepository: plainRepository,
      backend: ref.watch(localStorageScopeProvider).secureEntityBackend,
    );
  }
  return plainRepository;
});

final shoppingListsControllerProvider =
    NotifierProvider<ShoppingListsController, List<ShoppingList>>(
  ShoppingListsController.new,
);

final shoppingListsLoadProvider = FutureProvider<void>((ref) {
  ref.watch(shoppingListRepositoryProvider);
  return ref.watch(shoppingListsControllerProvider.notifier).load();
});

/// Одна закупка по идентификатору: правка другой её карточку не трогает.
final shoppingListByIdProvider =
    Provider.family<ShoppingList?, String>((ref, id) {
  return ref.watch(
    shoppingListsControllerProvider.select((lists) {
      for (final list in lists) {
        if (list.id == id) return list;
      }
      return null;
    }),
  );
});

/// Закупки, хранящиеся на устройстве.
///
/// Каждая правка сразу уходит в хранилище: в магазине галочку ставят на ходу,
/// и кнопки «Сохранить» там быть не может. Подтверждённая закупка держит
/// свой расход в финансах в согласии с собой: правка цены переписывает его,
/// удаление закупки удаляет и его.
class ShoppingListsController extends Notifier<List<ShoppingList>> {
  late ShoppingListRepository _repository;
  late SyncMutationObserver _sync;
  late Future<void> _loadFuture;

  @override
  List<ShoppingList> build() {
    _repository = ref.watch(shoppingListRepositoryProvider);
    _sync = ref.watch(syncMutationObserverProvider);
    _loadFuture = _load(ref);
    return const [];
  }

  Future<void> load() => _loadFuture;

  Future<void> _load(Ref source) async {
    final lists = await _repository.loadLists();
    if (source.mounted) state = lists;
  }

  /// Изменения вычисляются уже в очереди: при быстром вводе два нажатия
  /// могут относиться к разным полям одной и той же строки.
  Future<void> save(ShoppingList list) => _edit(list.id, (_) => list);

  Future<void> edit(
    ShoppingList original,
    ShoppingList Function(ShoppingList) change,
  ) =>
      _edit(original.id, (latest) => change(latest ?? original));

  Future<void> updateItem(
    String listId,
    String itemId,
    ShoppingItem Function(ShoppingItem) update,
  ) =>
      _edit(listId, (list) {
        if (list == null) return null;
        for (final item in list.items) {
          if (item.id == itemId) {
            final edited = update(item);
            return identical(edited, item) ? null : list.withItem(edited);
          }
        }
        return null;
      });

  Future<void> confirm(
    String id, {
    required String category,
    required String currencyCode,
  }) =>
      _edit(id, (list) {
        if (list == null || !canConfirmShopping(list)) return null;
        return list.copyWith(
          confirmedAt: list.confirmedAt ?? DateTime.now(),
          currencyCode: list.spentCurrencyCode ?? currencyCode,
        );
      }, category: category);

  ShoppingList? _holder(String id) =>
      state.where((list) => list.receipt?.id == id).firstOrNull;

  Future<ShoppingList?> holderOfReceipt(String receiptId) async {
    await ref.inSameDiary(_loadFuture);
    return _holder(receiptId);
  }

  /// Один чек может принадлежать только одной закупке. Поиск владельца
  /// и слияние ранее внесённого расхода выполняются в той же очереди.
  Future<ShoppingList?> attachReceipt(
    ShoppingList list,
    ShoppingReceipt receipt, {
    required String category,
  }) async {
    ShoppingList? conflict;
    await _edit(list.id, (latest) {
      final holder = _holder(receipt.id);
      if (holder != null && holder.id != list.id) {
        conflict = holder;
        return null;
      }
      return (latest ?? list).copyWith(
        receipt: receipt,
        confirmedAt: latest?.confirmedAt ?? DateTime.now(),
        currencyCode: FinanceReceipt.currencyCode,
      );
    }, category: category);
    return conflict;
  }

  Future<void> detachReceipt(String id) => _edit(
      id,
      (list) =>
          list?.receipt == null ? null : list!.copyWith(clearReceipt: true));

  Future<void> reopen(String id) => _edit(
      id,
      (list) => list?.isConfirmed == true
          ? list!.copyWith(clearConfirmation: true)
          : null);

  Future<void> delete(String id) => _edit(id, (_) => null, deleting: true);

  Future<void> _edit(
    String id,
    ShoppingList? Function(ShoppingList?) change, {
    bool deleting = false,
    String? category,
  }) async {
    final source = ref;
    await source.inSameDiary(_loadFuture);
    final lists = _repository;
    final sync = _sync;
    await source.writeDiary(() async {
      final old = state.where((list) => list.id == id).firstOrNull;
      var next = change(old)?.copyWith(updatedAt: DateTime.now());
      if (deleting ? old == null : next == null) return;
      if (next != null && next.isConfirmed && !canConfirmShopping(next)) {
        next = next.copyWith(clearConfirmation: true);
      }
      final after = [
        for (final row in state)
          if (row.id != id) row else if (next != null) next,
        if (old == null && next != null) next,
      ];
      if (deleting) {
        await source.inSameDiary(sync.shoppingListDeleted(id, DateTime.now()));
      }
      if (old?.isConfirmed == true || next?.isConfirmed == true) {
        await _saveLinked(source, old, next, after, category);
      } else {
        await lists.saveLists(after);
      }
      if (!source.mounted) return;
      state = after;
      if (!deleting) sync.shoppingListsChanged();
    }, recover: () => _load(source));
  }

  /// Правка закупки следует за существующим расходом. Удалённую вручную
  /// операцию создаёт заново лишь явное подтверждение или прикрепление чека.
  Future<void> _saveLinked(
    Ref source,
    ShoppingList? old,
    ShoppingList? next,
    List<ShoppingList> after,
    String? category,
  ) async {
    final finance = source.read(financeControllerProvider.notifier);
    await source.inSameDiary(finance.load());
    final existing =
        source.read(financeEntryByIdProvider((next ?? old!).expenseId));
    final receiptId = next?.receipt?.id;
    final separate = receiptId == null || category == null
        ? null
        : source.read(financeEntryByIdProvider(receiptId));
    FinanceEntry? entry;
    String? removeId;
    if (next == null || !next.isConfirmed) {
      removeId = existing?.id;
    } else if (existing != null || category != null) {
      removeId = separate?.id;
      final expense = shoppingExpense(
        next,
        category: existing?.category ?? separate?.category ?? category!,
        currencyCode: next.spentCurrencyCode ?? existing!.currencyCode,
        now: DateTime.now(),
        createdAt: existing?.createdAt ?? separate?.createdAt,
        budgetId: existing?.budgetId ?? separate?.budgetId,
      );
      if (existing == null ||
          expense.amount != existing.amount ||
          expense.currencyCode != existing.currencyCode ||
          expense.description != existing.description ||
          expense.occurredOn != existing.occurredOn ||
          expense.budgetId != existing.budgetId) {
        entry = expense;
      }
    }
    if (entry == null && removeId == null) return _repository.saveLists(after);
    await finance.saveShoppingCheckout(ShoppingCheckout(
      lists: _repository,
      before: state,
      after: after,
      database: source.read(localStorageScopeProvider).secureEntityBackend,
      expense: entry,
      removeId: removeId,
    ));
  }

  Future<void> replaceAll(List<ShoppingList> lists) => _replace(() => lists);

  Future<void> replaceAllFromSync(
    List<ShoppingList> lists, {
    required List<ShoppingList> baseline,
  }) =>
      _replace(() => mergeSyncedEntities(
            incoming: lists,
            current: state,
            baseline: baseline,
            idOf: (list) => list.id,
            updatedAtOf: (list) => list.updatedAt,
          ));

  Future<void> _replace(List<ShoppingList> Function() change) async {
    await ref.inSameDiary(_loadFuture);
    await ref.commitDiary<List<ShoppingList>>(
      change: change,
      save: _repository.saveLists,
      reload: _repository.loadLists,
      publish: (lists) => state = lists,
    );
  }
}
