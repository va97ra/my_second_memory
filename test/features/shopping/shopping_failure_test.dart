import 'dart:async';

import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/finance/finance.dart';
import 'package:ezhednevnik_v2/src/features/shopping/state/shopping_lists_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/provider_test_support.dart';

void main() {
  final day = DateTime(2026, 9, 4);
  ShoppingList trip(String id) => ShoppingList(
        id: id,
        createdAt: day,
        updatedAt: day,
        items: [
          ShoppingItem(
              id: 'tea',
              name: 'Чай',
              price: '23.45',
              bought: true,
              createdAt: day),
          ShoppingItem(id: 'oil', name: 'Масло', price: '100', createdAt: day),
        ],
      );
  final receipt =
      ShoppingReceipt(id: 'receipt_trip', amount: '90', occurredOn: day);
  late _Trips trips;
  late _Ledger ledger;
  late ShoppingListsController shopping;
  late FinanceController finance;
  Future<void> confirm() =>
      shopping.confirm('a', category: 'Еда', currencyCode: 'RUB');
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    trips = _Trips()..rows = [trip('a'), trip('b')];
    ledger = _Ledger();
    final c = testContainer(overrides: [
      shoppingListRepositoryProvider.overrideWithValue(trips),
      financeRepositoryProvider.overrideWithValue(ledger),
    ]);
    shopping = c.read(shoppingListsControllerProvider.notifier);
    finance = c.read(financeControllerProvider.notifier);
    await Future.wait([shopping.load(), finance.load()]);
  });

  test('неудавшееся подтверждение не оставляет расхода, повтор пишет один',
      () async {
    trips.reject = true;
    await expectLater(confirm(), throwsStateError);
    expect(shopping.state.first.isConfirmed, isFalse);
    expect(await ledger.loadAll(), isEmpty);
    expect(finance.state, isEmpty);
    trips.reject = false;
    await confirm();
    expect(finance.state.single.amount, '23.45');
    expect((await ledger.loadAll()).single.amount, '23.45');
  });
  test('отказ финансов оставляет прежнюю цену, дату и лимит', () async {
    final first = trip('a').copyWith(confirmedAt: day, currencyCode: 'RUB');
    await shopping.replaceAll([first]);
    await finance.add(shoppingExpense(first,
        category: 'Еда', currencyCode: 'RUB', now: day, budgetId: 'trip'));
    Future<void> edit() =>
        shopping.updateItem('a', 'tea', (item) => item.copyWith(price: '60'));
    ledger.refuse = true;
    await expectLater(edit(), throwsStateError);
    expect(trips.rows.single.items.first.price, '23.45');
    expect(shopping.state.single.items.first.price, '23.45');
    expect(finance.state.single.amount, '23.45');
    ledger.refuse = false;
    await edit();
    expect(finance.state.single.amount, '60');
    expect(finance.state.single.budgetId, 'trip');
    expect(finance.state.single.occurredOn, day);
  });
  test('отказ при снятии подтверждения сохраняет расход и связь', () async {
    await confirm();
    trips.reject = true;
    await expectLater(shopping.reopen('a'), throwsStateError);
    expect(shopping.state.first.isConfirmed, isTrue);
    expect(finance.state.single.id, trips.rows.first.expenseId);
    expect((await ledger.loadAll()).single.id, trips.rows.first.expenseId);
  });
  test('отказ удаления расхода сохраняет подтверждённый список', () async {
    await confirm();
    ledger.refuse = true;
    await expectLater(shopping.delete('a'), throwsStateError);
    expect(trips.rows.first.isConfirmed, isTrue);
    expect(shopping.state.first.id, 'a');
    expect(finance.state.single.id, trips.rows.first.expenseId);
    ledger.refuse = false;
    await shopping.delete('a');
    expect(trips.rows.single.id, 'b');
    expect(await ledger.loadAll(), isEmpty);
  });
  test('неудачное присоединение чека не теряет отдельную запись и её лимит',
      () async {
    await finance.add(FinanceEntry(
        id: receipt.id,
        kind: FinanceEntryKind.expense,
        amount: '90',
        currencyCode: 'RUB',
        category: 'Еда',
        occurredOn: day,
        createdAt: day,
        updatedAt: day,
        budgetId: 'trip'));
    Future<ShoppingList?> attach() =>
        shopping.attachReceipt(trip('a'), receipt, category: 'Другое');
    trips.reject = true;
    await expectLater(attach(), throwsStateError);
    expect((await ledger.loadAll()).single.id, receipt.id);
    expect(finance.state.single.budgetId, 'trip');
    expect(shopping.state.first.receipt, isNull);
    trips.reject = false;
    await attach();
    expect(finance.state.single.id, trip('a').expenseId);
    expect(finance.state.single.budgetId, 'trip');
    expect(finance.state.single.category, 'Еда');
  });
  test('два параллельных присоединения одного чека не удваивают трату',
      () async {
    final holders = await Future.wait([
      for (final row in trips.rows)
        shopping.attachReceipt(row, receipt, category: 'Еда')
    ]);
    expect(holders.whereType<ShoppingList>().single.id, 'a');
    expect(trips.rows.where((e) => e.receipt != null), hasLength(1));
    expect(finance.state, hasLength(1));
  });
  test('сканирование в финансах проверяет принадлежность чека в очереди',
      () async {
    final scanned = FinanceReceipt.tryParse(
      't=20261127T1423&s=611.50&fn=9999000000000001&i=12345&fp=1234567890&n=1',
    )!;
    final slip = ShoppingReceipt(
        id: await financeReceiptEntryId(scanned),
        amount: scanned.amount,
        occurredOn: scanned.occurredOn);
    final attaching = shopping.attachReceipt(trip('a'), slip, category: 'Еда');
    final importing = finance.importReceipt(scanned, category: 'Отдельный чек');
    await attaching;
    expect((await importing).added, isFalse);
    expect((await ledger.loadAll()).single.id, trip('a').expenseId);
  });
  test('галочка после отказа соседней не восстанавливает неудачную правку',
      () async {
    trips.block = Completer<void>();
    final failed = expectLater(
        shopping.updateItem('a', 'tea', (item) => item.copyWith(bought: false)),
        throwsStateError);
    await trips.started.future;
    final second =
        shopping.updateItem('a', 'oil', (item) => item.copyWith(bought: true));
    await Future<void>.delayed(Duration.zero);
    trips.block!.complete();
    await failed;
    await second;
    expect(shopping.state.first.items.every((e) => e.bought), isTrue);
    expect(trips.rows.first.items.every((e) => e.bought), isTrue);
  });
}

class _Trips implements ShoppingListRepository {
  List<ShoppingList> rows = [];
  bool reject = false;
  final started = Completer<void>();
  Completer<void>? block;
  @override
  Future<List<ShoppingList>> loadLists() async => rows;
  @override
  Future<void> saveLists(List<ShoppingList> lists) async {
    if (!started.isCompleted) {
      started.complete();
      if (block != null) {
        await block!.future;
        throw StateError('no space');
      }
    }
    if (reject) throw StateError('no space');
    rows = lists;
  }
}

class _Ledger extends LocalFinanceRepository {
  bool refuse = false;
  @override
  Future<void> replaceAll(List<FinanceEntry> entries) async {
    if (refuse) throw StateError('no space');
    await super.replaceAll(entries);
  }
}
