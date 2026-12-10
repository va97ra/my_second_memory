import 'package:ez_core/ez_core.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  final _writes = SequentialTaskQueue();

  @override
  List<ShoppingList> build() {
    _repository = ref.watch(shoppingListRepositoryProvider);
    _sync = ref.watch(syncMutationObserverProvider);
    _loadFuture = _load();
    return const [];
  }

  Future<void> load() => _loadFuture;

  Future<void> _load() async {
    final lists = await _repository.loadLists();
    if (ref.mounted) state = lists;
  }

  /// Записывает новую или изменённую закупку.
  Future<void> save(ShoppingList list) async {
    await _loadFuture;
    await _saveLoaded(list);
  }

  /// Правка отдельного поля применяется к последней версии товара.
  Future<void> updateItem(
    String listId,
    String itemId,
    ShoppingItem Function(ShoppingItem) update,
  ) async {
    await _loadFuture;
    final list = _byId(listId);
    if (list == null) return;
    for (final item in list.items) {
      if (item.id == itemId) {
        final edited = update(item);
        if (!identical(edited, item)) await _saveLoaded(list.withItem(edited));
        return;
      }
    }
  }

  Future<void> _saveLoaded(ShoppingList list) async {
    final saved = list.copyWith(updatedAt: DateTime.now());
    final exists = state.any((existing) => existing.id == saved.id);
    state = exists
        ? [
            for (final existing in state)
              if (existing.id == saved.id) saved else existing,
          ]
        : [...state, saved];
    await _persist();
    _sync.shoppingListsChanged();
    final latest = _byId(saved.id);
    if (latest != null && latest.isConfirmed) await _refreshExpense(latest);
  }

  /// Записывает сумму в расходы и помечает закупку подтверждённой.
  Future<void> confirm(
    String id, {
    required String category,
    required String currencyCode,
  }) async {
    await _loadFuture;
    final list = _byId(id);
    if (list == null || !canConfirmShopping(list)) return;
    final now = DateTime.now();
    final finance = ref.read(financeControllerProvider.notifier);
    await finance.load();
    final existing = ref.read(financeEntryByIdProvider(list.expenseId));
    final currency = list.spentCurrencyCode ?? currencyCode;
    final expense = shoppingExpense(
      list,
      category: existing?.category ?? category,
      currencyCode: currency,
      now: now,
      createdAt: existing?.createdAt,
    );
    await (existing == null ? finance.add(expense) : finance.update(expense));
    await save(list.copyWith(confirmedAt: now, currencyCode: currency));
  }

  /// Закупка, к которой приложен чек с этим идентификатором, или `null`.
  Future<ShoppingList?> holderOfReceipt(String receiptId) async {
    await _loadFuture;
    for (final list in state) {
      if (list.receipt?.id == receiptId) return list;
    }
    return null;
  }

  /// Прикладывает чек и подтверждает закупку на его сумму.
  ///
  /// Тот же чек, раньше заведённый в финансах отдельно, сливается в расход
  /// закупки: покупка одна — и расход один. Если чек уже лежит в другой
  /// закупке, ничего не меняется, а возвращается та закупка.
  Future<ShoppingList?> attachReceipt(
    ShoppingList list,
    ShoppingReceipt receipt, {
    required String category,
  }) async {
    final holder = await holderOfReceipt(receipt.id);
    if (holder != null && holder.id != list.id) return holder;
    final now = DateTime.now();
    final attached = (_byId(list.id) ?? list).copyWith(
      receipt: receipt,
      confirmedAt: now,
      currencyCode: FinanceReceipt.currencyCode,
    );
    final finance = ref.read(financeControllerProvider.notifier);
    await finance.load();
    final existing = ref.read(financeEntryByIdProvider(attached.expenseId));
    final separate = ref.read(financeEntryByIdProvider(receipt.id));
    final expense = shoppingExpense(
      attached,
      category: existing?.category ?? separate?.category ?? category,
      currencyCode: FinanceReceipt.currencyCode,
      now: now,
      createdAt: existing?.createdAt,
    );
    await (existing == null ? finance.add(expense) : finance.update(expense));
    if (separate != null) await finance.delete(separate.id);
    await save(attached);
    return null;
  }

  /// Убирает чек: сумма снова складывается из строк. Если без чека ничего
  /// не куплено, подтверждение снимается.
  Future<void> detachReceipt(String id) async {
    await _loadFuture;
    final list = _byId(id);
    if (list == null || list.receipt == null) return;
    await _saveLoaded(list.copyWith(clearReceipt: true));
  }

  /// Снимает подтверждение: расход уходит из финансов.
  Future<void> reopen(String id) async {
    await _loadFuture;
    final list = _byId(id);
    if (list == null || !list.isConfirmed) return;
    await _deleteExpense(list);
    await save(list.copyWith(clearConfirmation: true));
  }

  Future<void> delete(String id) async {
    await _loadFuture;
    final list = _byId(id);
    if (list == null) return;
    final deletedAt = DateTime.now();
    await _sync.shoppingListDeleted(id, deletedAt);
    state = [
      for (final existing in state)
        if (existing.id != id) existing,
    ];
    await _persist();
    if (list.isConfirmed) await _deleteExpense(list);
  }

  Future<void> replaceAll(List<ShoppingList> lists) async {
    await _loadFuture;
    state = lists;
    await _persist();
  }

  Future<void> replaceAllFromSync(
    List<ShoppingList> lists, {
    required List<ShoppingList> baseline,
  }) async {
    await _loadFuture;
    state = mergeSyncedEntities(
      incoming: lists,
      current: state,
      baseline: baseline,
      idOf: (list) => list.id,
      updatedAtOf: (list) => list.updatedAt,
    );
    await _persist();
  }

  ShoppingList? _byId(String id) {
    for (final list in state) {
      if (list.id == id) return list;
    }
    return null;
  }

  /// Цены поправили после подтверждения — расход идёт следом. Если человек
  /// сам удалил расход в финансах, он не возвращается: удаление было
  /// намеренным. Если купленного не осталось вовсе, подтверждение снимается.
  Future<void> _refreshExpense(ShoppingList list) async {
    if (!canConfirmShopping(list)) return reopen(list.id);
    final finance = ref.read(financeControllerProvider.notifier);
    await finance.load();
    final existing = ref.read(financeEntryByIdProvider(list.expenseId));
    if (existing == null) return;
    final expense = shoppingExpense(
      list,
      category: existing.category,
      currencyCode: list.spentCurrencyCode ?? existing.currencyCode,
      now: DateTime.now(),
      createdAt: existing.createdAt,
    );
    if (expense.amount == existing.amount &&
        expense.currencyCode == existing.currencyCode &&
        expense.description == existing.description &&
        expense.occurredOn == existing.occurredOn) {
      return;
    }
    await finance.update(expense);
  }

  Future<void> _deleteExpense(ShoppingList list) async {
    final finance = ref.read(financeControllerProvider.notifier);
    await finance.load();
    if (ref.read(financeEntryByIdProvider(list.expenseId)) == null) return;
    await finance.delete(list.expenseId);
  }

  Future<void> _persist() {
    final snapshot = state;
    return _writes.add(() => _repository.saveLists(snapshot));
  }
}
