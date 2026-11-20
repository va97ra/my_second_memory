import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/shopping/ui/widgets/shopping_footer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _day = DateTime(2026, 11, 20);

ShoppingList _list({String? price}) => ShoppingList(
      id: 'groceries',
      items: [
        ShoppingItem(
          id: 'milk',
          name: 'Молоко',
          price: price,
          bought: price != null,
          createdAt: _day,
        ),
      ],
      createdAt: _day,
      updatedAt: _day,
    );

Widget _footer(ShoppingList list) => MaterialApp(
      home: Scaffold(
        body: ShoppingFooter(
          list: list,
          currencyCode: 'RUB',
          onConfirm: () {},
          onReopen: () {},
        ),
      ),
    );

void main() {
  testWidgets('without a single price there is no confirm button at all',
      (tester) async {
    // Список составляют дома, цены вписывают в магазине. Серая неактивная
    // кнопка на этом этапе только сбивала.
    await tester.pumpWidget(_footer(_list()));

    expect(find.byKey(const ValueKey('shopping_confirm')), findsNothing);
  });

  testWidgets('the first price brings the confirm button', (tester) async {
    await tester.pumpWidget(_footer(_list()));
    await tester.pumpWidget(_footer(_list(price: '89')));
    await tester.pumpAndSettle();

    final button = find.byKey(const ValueKey('shopping_confirm'));
    expect(button, findsOneWidget);
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
  });
}
