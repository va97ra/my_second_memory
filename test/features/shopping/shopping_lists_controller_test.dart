import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/finance/state/finance_controller.dart';
import 'package:ezhednevnik_v2/src/features/shopping/state/shopping_lists_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/provider_test_support.dart';

final _day = DateTime(2026, 11, 20);

ShoppingList _groceries() => ShoppingList(
      id: 'groceries',
      plannedOn: _day,
      items: [
        ShoppingItem(
          id: 'milk',
          name: 'Молоко',
          price: '89',
          bought: true,
          createdAt: _day,
        ),
        ShoppingItem(id: 'coffee', name: 'Кофе', createdAt: _day),
      ],
      createdAt: _day,
      updatedAt: _day,
    );

Future<(ShoppingListsController, ProviderContainer)> _start() async {
  SharedPreferences.setMockInitialValues({});
  final container = testContainer(overrides: [
    shoppingListRepositoryProvider
        .overrideWithValue(const LocalShoppingListRepository()),
    financeRepositoryProvider.overrideWithValue(const LocalFinanceRepository()),
  ]);
  final controller = container.read(shoppingListsControllerProvider.notifier);
  await controller.load();
  return (controller, container);
}

FinanceEntry? _expense(ProviderContainer container) => container
    .read(financeEntryByIdProvider(ShoppingList.expenseIdFor('groceries')));

Future<void> _confirm(ShoppingListsController controller) =>
    controller.confirm('groceries', category: 'Продукты', currencyCode: 'RUB');

void main() {
  test('confirming puts the total into expenses once', () async {
    final (controller, container) = await _start();
    await controller.save(_groceries());

    await _confirm(controller);
    await _confirm(controller);

    expect(controller.state.single.isConfirmed, isTrue);
    expect(container.read(financeControllerProvider), hasLength(1));
    expect(_expense(container)!.amount, '89');
    expect(_expense(container)!.category, 'Продукты');
  });

  test('a price changed after confirming changes the same expense', () async {
    final (controller, container) = await _start();
    await controller.save(_groceries());
    await _confirm(controller);

    final list = controller.state.single;
    await Future.wait([
      controller.updateItem(
        list.id,
        'coffee',
        (item) => item.copyWith(unitPrice: '5', bought: true),
      ),
      controller.updateItem(
        list.id,
        'coffee',
        (item) => item.copyWith(quantity: '3 шт'),
      ),
    ]);

    expect(container.read(financeControllerProvider), hasLength(1));
    expect(_expense(container)!.amount, '104');
    final saved =
        (await const LocalShoppingListRepository().loadLists()).single;
    expect(saved.items.last.unitPrice, '5');
    expect(saved.items.last.quantity, '3 шт');
  });

  test('reopening and deleting take the expense away', () async {
    final (controller, container) = await _start();
    await controller.save(_groceries());
    await _confirm(controller);

    await controller.reopen('groceries');
    expect(controller.state.single.isConfirmed, isFalse);
    expect(_expense(container), isNull);

    await _confirm(controller);
    await controller.delete('groceries');

    expect(controller.state, isEmpty);
    expect(_expense(container), isNull);
    expect(await const LocalShoppingListRepository().loadLists(), isEmpty);
  });

  test('nothing bought cannot be confirmed', () async {
    final (controller, container) = await _start();
    final list = _groceries();
    await controller.save(list.withItem(
      list.items.first.copyWith(clearPrice: true),
    ));

    await _confirm(controller);

    expect(controller.state.single.isConfirmed, isFalse);
    expect(container.read(financeControllerProvider), isEmpty);
  });
}
