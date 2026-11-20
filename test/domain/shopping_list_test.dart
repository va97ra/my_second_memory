import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_test/flutter_test.dart';

final _day = DateTime(2026, 11, 20, 9);

ShoppingItem _item(
  String id, {
  String? price,
  bool bought = false,
  String quantity = '',
}) =>
    ShoppingItem(
      id: id,
      name: id,
      quantity: quantity,
      price: price,
      bought: bought,
      createdAt: _day,
    );

ShoppingList _list(List<ShoppingItem> items, {DateTime? updatedAt}) =>
    ShoppingList(
      id: 'list',
      title: 'Продукты',
      plannedOn: _day,
      startMinutes: 9 * 60,
      endMinutes: 11 * 60,
      items: items,
      createdAt: _day,
      updatedAt: updatedAt ?? _day,
    );

void main() {
  test('the total counts only bought goods with a price', () {
    final list = _list([
      _item('сметана', price: '89', bought: true),
      _item('молоко', price: '178.5', bought: true),
      _item('кофе', price: '700'),
      _item('хлеб', bought: true),
    ]);

    expect(list.total.toString(), '267.5');
    expect(list.boughtItems, hasLength(3));
    expect(canConfirmShopping(list), isTrue);
    expect(canConfirmShopping(_list([_item('хлеб', bought: true)])), isFalse);
  });

  test('a price is a positive amount without trailing zeros', () {
    expect(_item('a', price: '12,50').price, '12.5');
    expect(() => _item('a', price: '0'), throwsFormatException);
    expect(tryNormalizedMoneyAmount('12,'), isNull);
    expect(tryNormalizedMoneyAmount(''), isNull);
  });

  test('new goods go on top', () {
    final list = _list([_item('старое')]).withItemsAdded([
      _item('первое'),
      _item('второе'),
    ]);

    expect(list.items.map((item) => item.id), ['второе', 'первое', 'старое']);
  });

  test('json keeps the day without a time zone shift', () {
    final list = _list([_item('молоко', price: '89', bought: true)]);
    final json = list.toJson();

    expect(json['plannedOn'], '2026-11-20');
    expect(ShoppingList.fromJson(json).toJson(), json);
    expect(ShoppingList.fromJson(json).plannedOn, DateTime(2026, 11, 20));
  });

  test('confirmation makes one expense whose id comes from the list', () {
    final list = _list([
      _item('сметана', price: '89', bought: true),
      _item('кофе'),
    ]);

    final expense = shoppingExpense(
      list,
      category: 'Продукты',
      currencyCode: 'RUB',
      now: DateTime(2026, 11, 21),
    );

    expect(expense.id, ShoppingList.expenseIdFor('list'));
    expect(expense.kind, FinanceEntryKind.expense);
    expect(expense.amount, '89');
    expect(expense.description, 'Продукты: сметана');
    expect(expense.occurredOn, DateTime(2026, 11, 20));
  });

  test('the catalog remembers quantity and suggests by the first letters', () {
    final catalog = ShoppingCatalog.fromHistory([
      _list(
        [_item('Молоко 3,2%', quantity: '2', bought: true, price: '89')],
        updatedAt: DateTime(2026, 11, 1),
      ),
      ShoppingList(
        id: 'other',
        items: [
          _item('Хлеб', bought: true),
          _item('Молоко 3,2%', bought: true, quantity: '2'),
        ],
        createdAt: _day,
        updatedAt: DateTime(2026, 11, 10),
      ),
    ]);

    expect(catalog.entryFor('молоко 3,2%')!.quantity, '2');
    expect(catalog.entryFor('Молоко 3,2%')!.boughtCount, 2);
    expect(
      catalog.suggest('мол', starter: ['Молоко', 'Мука']),
      ['Молоко 3,2%', 'Молоко'],
    );
    expect(
      catalog.frequent(
          since: DateTime(2026, 10, 1),
          excluding: {'хлеб'}).map((entry) => entry.name),
      ['Молоко 3,2%'],
    );
  });

  test('a good typed in by hand lands in the section it was given', () {
    final catalog = ShoppingCatalog.fromHistory([
      ShoppingList(
        id: 'own',
        items: [
          ShoppingItem(
            id: 'ryazhenka',
            name: 'Ряженка',
            section: 'dairy',
            createdAt: _day,
          ),
          _item('Без раздела'),
        ],
        createdAt: _day,
        updatedAt: _day,
      ),
    ]);

    expect(catalog.namesIn('dairy'), ['Ряженка']);
    expect(catalog.entryFor('ряженка')!.section, 'dairy');
    expect(catalog.namesIn('bread'), isEmpty);
  });
}
