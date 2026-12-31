import 'dart:async';

import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/accounts/state/accounts_controller.dart';
import 'package:ezhednevnik_v2/src/features/finance/finance.dart';
import 'package:ezhednevnik_v2/src/features/shift_schedules/state/shift_schedules_controller.dart';
import 'package:ezhednevnik_v2/src/features/shopping/state/shopping_hidden_templates_controller.dart';
import 'package:ezhednevnik_v2/src/features/shopping/state/shopping_lists_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/provider_test_support.dart';

void main() {
  final now = DateTime(2026, 12, 12);
  AccountItem account(String id) => AccountItem(
      id: id,
      serviceName: id,
      login: '',
      password: '',
      createdAt: now,
      updatedAt: now);
  FinanceBudget budget(String id) => FinanceBudget(
      id: id,
      name: id,
      amount: '1500',
      currencyCode: 'RUB',
      createdAt: now,
      updatedAt: now);
  final list =
      ShoppingList(id: 'food', title: 'Food', createdAt: now, updatedAt: now);
  final shift = ShiftSchedule(
      id: 'shift',
      organizationName: 'Office',
      colorValue: 1,
      startDate: now,
      workDays: 2,
      restDays: 2,
      updatedAt: now);
  late _Store store;
  setUp(() => store = _Store());
  container() => testContainer(overrides: [
        accountRepositoryProvider.overrideWithValue(store),
        financeBudgetRepositoryProvider.overrideWithValue(store),
        shiftScheduleRepositoryProvider.overrideWithValue(store),
        shoppingListRepositoryProvider.overrideWithValue(store),
        shoppingHiddenTemplateRepositoryProvider.overrideWithValue(store),
      ]);

  test('отклонённый лимит не попадает в следующий снимок', () async {
    final c = container().read(financeBudgetsControllerProvider.notifier);
    await expectLater(c.save(budget('refused')), throwsStateError);
    store.deny = false;
    await c.save(budget('next'));
    expect(store.budgets.map((e) => e.id), ['next']);
    expect(c.state.map((e) => e.id), ['next']);
    store.deny = true;
    await expectLater(c.delete('next'), throwsStateError);
    expect(c.state.single.id, 'next');
  });

  test(
      'ожидающая правка аккаунта не возвращает запись, которую не удалось создать',
      () async {
    final c = container().read(accountsControllerProvider.notifier);
    store.gate = Completer<void>();
    final first = expectLater(c.add(account('refused')), throwsStateError);
    await store.started.future;
    final second = c.add(account('next'));
    await Future<void>.delayed(Duration.zero);
    store.gate!.complete();
    await first;
    await second;
    expect(store.accounts.map((e) => e.id), ['next']);
    expect(c.state.map((e) => e.id), ['next']);
  });

  test('отказ изменения графика оставляет прежние смены', () async {
    store.schedules = [shift];
    final c = container().read(shiftSchedulesControllerProvider.notifier);
    await expectLater(c.toggleEnabled(shift.id), throwsStateError);
    expect(c.state.single.isEnabled, shift.isEnabled);
    await expectLater(c.delete(shift.id), throwsStateError);
    expect(c.state.single.id, shift.id);
  });

  test('закупка сохраняет прежнее название и остаётся при отказе удаления',
      () async {
    store.lists = [list];
    final c = container().read(shoppingListsControllerProvider.notifier);
    await expectLater(c.save(list.copyWith(title: 'other')), throwsStateError);
    expect(c.state.single.title, list.title);
    await expectLater(c.delete(list.id), throwsStateError);
    expect(c.state.single.id, list.id);
  });

  test('заготовка остаётся на полке при отказе записи', () async {
    final c =
        container().read(shoppingHiddenTemplatesControllerProvider.notifier);
    await expectLater(c.hide('Молоко'), throwsStateError);
    expect(c.state, isEmpty);
  });

  test('изменение трат из облака не влияет на лимит, если запись отклонена',
      () async {
    store.budgets = [budget('stay')];
    final c = container().read(financeBudgetsControllerProvider.notifier);
    await expectLater(
        c.replaceAllFromSync([budget('remote')], baseline: store.budgets),
        throwsStateError);
    expect(c.state.single.id, 'stay');
  });
}

class _Store
    implements
        AccountRepository,
        FinanceBudgetRepository,
        ShiftScheduleRepository,
        ShoppingListRepository,
        ShoppingHiddenTemplateRepository {
  var deny = true;
  Completer<void>? gate;
  final started = Completer<void>();
  List<AccountItem> accounts = [];
  List<FinanceBudget> budgets = [];
  List<ShiftSchedule> schedules = [];
  List<ShoppingList> lists = [];
  List<ShoppingHiddenTemplate> hidden = [];

  Future<void> _save(void Function() commit) async {
    if (!started.isCompleted) {
      started.complete();
      if (gate != null) {
        await gate!.future;
        deny = false;
        throw StateError('write denied');
      }
    }
    if (deny) throw StateError('write denied');
    commit();
  }

  @override
  Future<List<AccountItem>> loadAccounts() async => accounts;
  @override
  Future<void> saveAccounts(List<AccountItem> rows) =>
      _save(() => accounts = rows);
  @override
  Future<List<FinanceBudget>> loadBudgets() async => budgets;
  @override
  Future<void> saveBudgets(List<FinanceBudget> rows) =>
      _save(() => budgets = rows);
  @override
  Future<List<ShiftSchedule>> loadSchedules() async => schedules;
  @override
  Future<void> saveSchedules(List<ShiftSchedule> rows) =>
      _save(() => schedules = rows);
  @override
  Future<List<ShoppingList>> loadLists() async => lists;
  @override
  Future<void> saveLists(List<ShoppingList> rows) => _save(() => lists = rows);
  @override
  Future<List<ShoppingHiddenTemplate>> loadHidden() async => hidden;
  @override
  Future<void> saveHidden(List<ShoppingHiddenTemplate> rows) =>
      _save(() => hidden = rows);
}
