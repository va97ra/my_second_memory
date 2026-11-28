import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/shopping/shopping.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();

  testWidgets('manual entry accepts quantity in dedicated field',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    late WidgetRef capturedRef;
    await tester.pumpWidget(
      testProviderScope(
        overrides: [
          shoppingListRepositoryProvider
              .overrideWithValue(const LocalShoppingListRepository()),
        ],
        child: MaterialApp(
          locale: const Locale('ru'),
          supportedLocales: const [Locale('ru'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Consumer(
            builder: (context, ref, _) {
              capturedRef = ref;
              return const ShoppingEditorScreen();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('shopping_add_strip')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('shopping_add_field')),
      'Яблоки',
    );
    await tester.enterText(
      find.byKey(const ValueKey('shopping_add_quantity_field')),
      '1,5 кг',
    );
    await tester.tap(find.byKey(const ValueKey('shopping_manual_add')));
    await tester.pumpAndSettle();

    final lists = capturedRef.read(shoppingListsControllerProvider);
    expect(lists, hasLength(1));
    final item = lists.single.items.single;
    expect(item.name, 'Яблоки');
    expect(item.quantity, '1,5 кг');
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('shopping_add_field')))
          .controller
          ?.text,
      isEmpty,
    );
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey('shopping_add_quantity_field')),
          )
          .controller
          ?.text,
      isEmpty,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('item and grand totals update from quantity and unit price',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final day = DateTime(2026, 11, 20);
    final repo = LocalShoppingListRepository();
    await repo.saveLists([
      ShoppingList(
        id: 'shop-1',
        plannedOn: day,
        items: [
          ShoppingItem(id: 'bread', name: 'Хлеб', createdAt: day),
          ShoppingItem(
            id: 'milk',
            name: 'Молоко',
            price: '10',
            bought: true,
            createdAt: day,
          ),
        ],
        createdAt: day,
        updatedAt: day,
      ),
    ]);

    late WidgetRef capturedRef;
    await tester.pumpWidget(
      testProviderScope(
        overrides: [shoppingListRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          locale: const Locale('ru'),
          supportedLocales: const [Locale('ru'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.3),
            ),
            child: child!,
          ),
          home: Consumer(
            builder: (context, ref, _) {
              capturedRef = ref;
              return const ShoppingEditorScreen(listId: 'shop-1');
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final quantityField = find.byKey(const ValueKey('shopping_quantity_bread'));
    final priceField = find.byKey(const ValueKey('shopping_price_bread'));
    final itemTotal = find.byKey(const ValueKey('shopping_item_total_bread'));
    final shoppingTotal = find.byKey(const ValueKey('shopping_total'));
    expect(quantityField, findsOneWidget);

    await tester.enterText(quantityField, '2 ');
    await tester.pump();
    await tester.enterText(quantityField, '3 шт');
    await tester.enterText(priceField, '5');
    await tester.pumpAndSettle();

    final updated = capturedRef.read(shoppingListByIdProvider('shop-1'))!;
    expect(updated.items.first.quantity, '3 шт');
    expect(updated.items.first.unitPrice, '5');
    expect(tester.widget<Text>(itemTotal).data, '15 ₽');
    expect(tester.widget<Text>(shoppingTotal).data, '25 ₽');
    expect(find.text('Итоговая сумма'), findsOneWidget);
    expect(tester.getTopLeft(itemTotal).dy,
        greaterThan(tester.getBottomLeft(priceField).dy));

    await tester.enterText(quantityField, '3,');
    await tester.pumpAndSettle();
    expect(find.text('Укажите число больше нуля'), findsOneWidget);
    expect(tester.widget<Text>(itemTotal).data, '15 ₽');
    await tester.enterText(quantityField, '3 шт');
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Хлеб'));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    final dialogQuantity = find.descendant(of: dialog, matching: quantityField);
    final dialogTotal = find.descendant(of: dialog, matching: itemTotal);
    final save = find.descendant(of: dialog, matching: find.text('Сохранить'));
    await tester.enterText(dialogQuantity, '4,');
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(dialog, findsOneWidget);
    await tester.enterText(dialogQuantity, '4 шт');
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(dialogTotal).data, '20 ₽');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
    expect(tester.widget<Text>(shoppingTotal).data, '30 ₽');
    expect(tester.takeException(), isNull);
  });
}
