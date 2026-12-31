import 'dart:async';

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

Widget _footer(ShoppingList list, {Future<void> Function()? confirm}) =>
    MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: ShoppingFooter(
            list: list,
            currencyCode: 'RUB',
            onConfirm: confirm ?? () async {},
            onReopen: () async {},
          ),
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
    expect(find.text('0\u00A0₽'), findsOneWidget);
  });

  testWidgets('the first price brings the confirm button', (tester) async {
    await tester.pumpWidget(_footer(_list()));
    await tester.pumpWidget(_footer(_list(price: '89')));
    await tester.pumpAndSettle();

    final button = find.byKey(const ValueKey('shopping_confirm'));
    expect(button, findsOneWidget);
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
    expect(
      find.descendant(of: button, matching: find.text('89\u00A0₽')),
      findsOneWidget,
    );
  });

  testWidgets('the centered total is a single action while saving',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final saved = Completer<void>();
    var presses = 0;
    await tester.pumpWidget(_footer(_list(price: '89'), confirm: () {
      presses++;
      return saved.future;
    }));
    await tester.pumpAndSettle();
    final button = find.byKey(const ValueKey('shopping_confirm'));
    final bounds = tester.getRect(button);
    expect(bounds.left, 12);
    expect(bounds.right, 308);
    expect(bounds.bottom, 592);
    expect(bounds.height, greaterThanOrEqualTo(68));

    final amount = find.byKey(const ValueKey('shopping_total'));
    await tester.tap(amount);
    await tester.tap(amount);
    await tester.pump();
    expect(presses, 1);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    saved.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('with a receipt the footer shows the receipt total',
      (tester) async {
    final list = _list(price: '89').copyWith(
      receipt: ShoppingReceipt(
        id: 'receipt_abc',
        amount: '611.5',
        occurredOn: _day,
      ),
    );
    await tester.pumpWidget(_footer(list));

    expect(find.text('Receipt total'), findsOneWidget);
    expect(find.text('611.50\u00A0₽'), findsOneWidget);
    expect(find.byKey(const ValueKey('shopping_confirm')), findsOneWidget);
  });
}
