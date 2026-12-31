import 'package:ez_data/ez_data.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/shopping/shopping.dart';
import 'package:ezhednevnik_v2/src/features/shopping/ui/widgets/shopping_item_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/widget_test_harness.dart';

const _repository = LocalShoppingListRepository();

Future<void> _openEditor(
  WidgetTester tester, {
  double width = 320,
  bool includeExtraItems = false,
}) async {
  await tester.binding.setSurfaceSize(Size(width, 700));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final now = DateUtils.dateOnly(DateTime.now());
  await _repository.saveLists([
    ShoppingList(
      id: 'groceries',
      plannedOn: now,
      startMinutes: 9 * 60,
      endMinutes: 11 * 60,
      items: [
        ShoppingItem(
          id: 'milk',
          name: 'Молоко',
          price: '10',
          bought: true,
          createdAt: now,
        ),
        if (includeExtraItems) ...[
          ShoppingItem(id: 'bread', name: 'Батон', createdAt: now),
          ShoppingItem(id: 'rice', name: 'Рис', createdAt: now),
        ],
      ],
      createdAt: now,
      updatedAt: now,
    ),
  ]);
  await tester.pumpWidget(testProviderScope(
    overrides: [shoppingListRepositoryProvider.overrideWithValue(_repository)],
    child: MaterialApp(
      theme: buildNotebookTheme(),
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const ShoppingEditorScreen(listId: 'groceries'),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  useTestEnvironment();

  testWidgets('date and time actions live in the editor menu', (tester) async {
    await _openEditor(tester);
    final menu = find.byKey(const ValueKey('shopping_menu'));
    final day = find.byKey(const ValueKey('shopping_day'));
    final time = find.byKey(const ValueKey('shopping_time'));
    expect(day, findsNothing);
    expect(time, findsNothing);
    expect(find.text('Сегодня'), findsNothing);

    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(find.text('Дата закупки'), findsOneWidget);
    expect(find.text('Время закупки'), findsOneWidget);
    expect(find.text('Сегодня'), findsOneWidget);
    final before = (await _repository.loadLists()).single.plannedOn!;
    await tester.tap(day);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'Завтра'));
    await tester.pumpAndSettle();
    expect((await _repository.loadLists()).single.plannedOn,
        DateUtils.addDaysToDate(before, 1));
    expect(day, findsNothing);

    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(time);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'Без времени'));
    await tester.pumpAndSettle();
    final saved = (await _repository.loadLists()).single;
    expect(saved.startMinutes, isNull);
    expect(saved.endMinutes, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact item fields and trash action belong to their own item',
      (tester) async {
    await _openEditor(tester, width: 360, includeExtraItems: true);
    final milk = find.widgetWithText(ShoppingItemRow, 'Молоко');
    final bread = find.widgetWithText(ShoppingItemRow, 'Батон');
    final rice = find.widgetWithText(ShoppingItemRow, 'Рис');
    final quantity = find.byKey(const ValueKey('shopping_quantity_milk'));
    final price = find.byKey(const ValueKey('shopping_price_milk'));
    final subtotal = find.byKey(const ValueKey('shopping_item_total_milk'));
    final subtotalBox =
        find.ancestor(of: subtotal, matching: find.byType(Container)).first;

    for (final field in [quantity, price]) {
      final input =
          find.descendant(of: field, matching: find.byType(InputDecorator));
      expect(tester.getSize(input).height, inInclusiveRange(28.0, 34.0));
    }
    expect(tester.getSize(subtotalBox).height, 32);
    expect(tester.getTopLeft(bread).dy - tester.getBottomLeft(milk).dy, 2);
    expect(tester.getTopLeft(rice).dy - tester.getBottomLeft(bread).dy, 2);
    Color? rowColor(String itemId) {
      final swipe = find.byKey(ValueKey('shopping_row_$itemId'));
      final box = tester.widget<Dismissible>(swipe).child as DecoratedBox;
      return (box.decoration as BoxDecoration).color;
    }

    final gray = rowColor('milk');
    final light = rowColor('bread');
    expect(gray, isNot(light));
    expect(rowColor('rice'), gray);

    await tester
        .tap(find.descendant(of: quantity, matching: find.text('Количество')));
    await tester.pump();
    final editable =
        find.descendant(of: quantity, matching: find.byType(EditableText));
    expect(tester.widget<EditableText>(editable).focusNode.hasFocus, isTrue);

    final removeBread = find.byKey(const ValueKey('shopping_remove_bread'));
    expect(
        tester
            .widget<Icon>(
                find.descendant(of: removeBread, matching: find.byType(Icon)))
            .icon,
        Icons.delete_outline_rounded);
    await tester.tap(removeBread);
    await tester.pumpAndSettle();
    expect(bread, findsNothing);
    expect(milk, findsOneWidget);
    expect(rowColor('rice'), light);
    expect((await _repository.loadLists()).single.items.map((item) => item.id),
        ['milk', 'rice']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('goods from the shelf land in the purchase with one button',
      (tester) async {
    await _openEditor(tester);
    final footer = find.byKey(const ValueKey('shopping_confirm'));
    final footerBounds = tester.getRect(footer);
    final put = find.byKey(const ValueKey('shopping_put'));

    Finder good(String name) => find.byKey(ValueKey('shopping_good_$name'));
    Future<void> press(String name, String key) async {
      final button = find.descendant(
          of: good(name), matching: find.byKey(ValueKey('shopping_$key')));
      await tester.scrollUntilVisible(
        button,
        60,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('shopping_shelf_dairy')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byKey(const ValueKey('shopping_open_shelf')));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(put).onPressed, isNull);
    // Частого пока мало, поэтому полка открыта на обычном отделе.
    await tester.tap(find.byKey(const ValueKey('shopping_section_frequent')));
    await tester.pumpAndSettle();
    expect(good('Молоко'), findsOneWidget);
    expect(good('Сыр'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('shopping_section_dairy')));
    await tester.pumpAndSettle();

    await press('Сыр', 'more');
    await press('Сыр', 'more');
    await press('Кефир', 'more');
    await press('Кефир', 'less');
    await press('Творог', 'more');
    expect(find.descendant(of: good('Сыр'), matching: find.text('2')),
        findsOneWidget);
    expect(find.text('Положить в корзину · 2'), findsOneWidget);

    // Закрытая полка выбранного не теряет.
    Navigator.of(tester.element(put)).pop();
    await tester.pumpAndSettle();
    expect((await _repository.loadLists()).single.items, hasLength(1));
    expect(find.text('Выбрать товары · 2'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('shopping_open_shelf')));
    await tester.pumpAndSettle();
    await tester.tap(put);
    await tester.pumpAndSettle();

    expect(put, findsNothing);
    expect(find.text('Выбрать товары'), findsOneWidget);
    expect(find.widgetWithText(ShoppingItemRow, 'Сыр'), findsOneWidget);
    expect(
      [
        for (final item in (await _repository.loadLists()).single.items)
          '${item.name} ${item.quantity}'.trim(),
      ],
      ['Творог 1', 'Сыр 2', 'Молоко'],
    );
    expect(tester.getRect(footer), footerBounds);

    await tester.tap(find.byKey(const ValueKey('shopping_total')));
    await tester.pumpAndSettle();
    expect((await _repository.loadLists()).single.isConfirmed, isTrue);
    expect(find.byKey(const ValueKey('shopping_reopen')), findsOneWidget);
    expect(find.byKey(const ValueKey('shopping_confirm')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final (width, scale) in [(320.0, 2.0), (360.0, 1.3), (840.0, 1.0)]) {
    testWidgets('the shelf fits ${width.toInt()} at scale $scale',
        (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _openEditor(tester, width: width);
      await tester.tap(find.byKey(const ValueKey('shopping_open_shelf')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('shopping_more')).first);
      await tester.pumpAndSettle();
      for (final key in ['more', 'less']) {
        final size =
            tester.getSize(find.byKey(ValueKey('shopping_$key')).first);
        expect(size.width, greaterThanOrEqualTo(44));
        expect(size.height, greaterThanOrEqualTo(44));
      }
      expect(
          find.byKey(const ValueKey('shopping_put')).hitTestable(), findsOne);
      expect(
          find.byKey(const ValueKey('shopping_new')).hitTestable(), findsOne);

      // С клавиатурой на экране остаются и поле, и кнопка.
      tester.view.viewInsets =
          FakeViewPadding(bottom: 260 * tester.view.devicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await tester.enterText(
          find.byKey(const ValueKey('shopping_search')), 'сы');
      await tester.pumpAndSettle();
      expect(
          find.byKey(const ValueKey('shopping_put')).hitTestable(), findsOne);
      expect(tester.takeException(), isNull);
    });
  }
}
