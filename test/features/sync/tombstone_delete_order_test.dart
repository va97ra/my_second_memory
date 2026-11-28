import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/accounts/state/accounts_controller.dart';
import 'package:ezhednevnik_v2/src/features/finance/state/finance_controller.dart';
import 'package:ezhednevnik_v2/src/features/shift_schedules/state/shift_schedules_controller.dart';
import 'package:ezhednevnik_v2/src/features/shopping/state/shopping_hidden_templates_controller.dart';
import 'package:ezhednevnik_v2/src/features/shopping/state/shopping_lists_controller.dart';
import 'package:ezhednevnik_v2/src/features/tool_data/state/tool_data_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/provider_test_support.dart';

class _FailingDeleteSyncObserver extends NoopSyncMutationObserver {
  Never _fail() => throw StateError('tombstone write failed');

  @override
  Future<void> shoppingListDeleted(String id, DateTime deletedAt) async =>
      _fail();

  @override
  Future<void> shoppingHiddenTemplateDeleted(
          String id, DateTime deletedAt) async =>
      _fail();

  @override
  Future<void> financeEntryDeleted(String id, DateTime deletedAt) async =>
      _fail();

  @override
  Future<void> accountDeleted(String id, DateTime deletedAt) async => _fail();

  @override
  Future<void> shiftScheduleDeleted(String id, DateTime deletedAt) async =>
      _fail();

  @override
  Future<void> toolCalculationDeleted(String id, DateTime deletedAt) async =>
      _fail();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  final now = DateTime(2026, 11, 20);

  test(
      'controllers persist cloud tombstone before deleting local entity',
      () async {
    final container = testContainer(
      sync: _FailingDeleteSyncObserver(),
      overrides: [
        shoppingListRepositoryProvider
            .overrideWithValue(const LocalShoppingListRepository()),
        shoppingHiddenTemplateRepositoryProvider
            .overrideWithValue(const LocalShoppingHiddenTemplateRepository()),
        financeRepositoryProvider
            .overrideWithValue(const LocalFinanceRepository()),
        accountRepositoryProvider
            .overrideWithValue(const LocalAccountRepository()),
        shiftScheduleRepositoryProvider
            .overrideWithValue(const LocalShiftScheduleRepository()),
        toolDataRepositoryProvider
            .overrideWithValue(const LocalToolDataRepository()),
      ],
    );

    final shopping = container.read(shoppingListsControllerProvider.notifier);
    await shopping.save(ShoppingList(
      id: 'shop-1',
      plannedOn: now,
      createdAt: now,
      updatedAt: now,
    ));
    await expectLater(shopping.delete('shop-1'), throwsStateError);
    expect(shopping.state.map((e) => e.id), ['shop-1']);
    expect(
      (await const LocalShoppingListRepository().loadLists()).map((e) => e.id),
      ['shop-1'],
    );

    final hidden =
        container.read(shoppingHiddenTemplatesControllerProvider.notifier);
    await hidden.hide('Молоко');
    await expectLater(hidden.unhide('Молоко'), throwsStateError);
    expect(hidden.state.map((e) => e.name), ['Молоко']);
    expect(
      (await const LocalShoppingHiddenTemplateRepository().loadHidden())
          .map((e) => e.name),
      ['Молоко'],
    );

    final finance = container.read(financeControllerProvider.notifier);
    await finance.add(FinanceEntry(
      id: 'fin-1',
      kind: FinanceEntryKind.expense,
      amount: '100',
      currencyCode: 'RUB',
      category: 'Еда',
      occurredOn: now,
      createdAt: now,
      updatedAt: now,
    ));
    await expectLater(finance.delete('fin-1'), throwsStateError);
    expect(finance.state.map((e) => e.id), ['fin-1']);
    expect(
      (await const LocalFinanceRepository().loadAll()).map((e) => e.id),
      ['fin-1'],
    );

    final accounts = container.read(accountsControllerProvider.notifier);
    await accounts.add(AccountItem(
      id: 'acc-1',
      serviceName: 'Mail',
      login: 'u',
      password: 'p',
      createdAt: now,
      updatedAt: now,
    ));
    await expectLater(accounts.delete('acc-1'), throwsStateError);
    expect(accounts.state.map((e) => e.id), ['acc-1']);
    expect(
      (await const LocalAccountRepository().loadAccounts()).map((e) => e.id),
      ['acc-1'],
    );

    final shifts = container.read(shiftSchedulesControllerProvider.notifier);
    await shifts.add(ShiftSchedule(
      id: 'shift-1',
      organizationName: 'Смена',
      colorValue: 0xFF1976D2,
      startDate: now,
      workDays: 2,
      restDays: 2,
      updatedAt: now,
    ));
    await expectLater(shifts.delete('shift-1'), throwsStateError);
    expect(shifts.state.map((e) => e.id), ['shift-1']);
    expect(
      (await const LocalShiftScheduleRepository().loadSchedules())
          .map((e) => e.id),
      ['shift-1'],
    );

    final tools = container.read(toolDataControllerProvider.notifier);
    await tools.saveCalculation(SavedToolCalculation(
      id: 'calc-1',
      name: 'Расчёт',
      payload: const SavedConversionPayload(
        category: 'length',
        fromUnit: 'm',
        toUnit: 'cm',
        value: 1,
      ),
      createdAt: now,
      updatedAt: now,
    ));
    await expectLater(tools.deleteCalculation('calc-1'), throwsStateError);
    expect(tools.snapshot.calculations.map((e) => e.id), ['calc-1']);
    expect(
      (await const LocalToolDataRepository().load())
          .calculations
          .map((e) => e.id),
      ['calc-1'],
    );
  });
}
