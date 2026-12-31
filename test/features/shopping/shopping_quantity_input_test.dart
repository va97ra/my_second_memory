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

  /// Карточка новой закупки, в которой ещё ничего нет.
  Future<WidgetRef> openEditor(
    WidgetTester tester, {
    Size size = const Size(360, 800),
    double scale = 1,
    ShoppingListRepository? repository,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    late WidgetRef editor;
    await tester.pumpWidget(
      testProviderScope(
        overrides: [
          shoppingListRepositoryProvider.overrideWithValue(
              repository ?? const LocalShoppingListRepository()),
        ],
        child: MaterialApp(
          locale: const Locale('ru'),
          supportedLocales: const [Locale('ru'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: scale,
            maxScaleFactor: scale,
            child: child!,
          ),
          home: Consumer(
            builder: (context, ref, _) {
              editor = ref;
              return const ShoppingEditorScreen();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return editor;
  }

  Finder keyed(String key) => find.byKey(ValueKey(key));

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(keyed(key));
    await tester.tap(keyed(key));
    await tester.pumpAndSettle();
  }

  testWidgets(
      'отказ добавления и свайпа не закрывает выбор и не удаляет строку',
      (tester) async {
    final repo = _UnreliableLists();
    final editor = await openEditor(tester, repository: repo);
    await tap(tester, 'shopping_open_shelf');
    await tester.enterText(keyed('shopping_search'), 'Айва');
    await tester.pumpAndSettle();
    await tap(tester, 'shopping_new_named');
    await tap(tester, 'shopping_new_add');
    await tap(tester, 'shopping_put');
    expect(tester.takeException(), isNull);
    expect(find.text('Ошибка сохранения'), findsOneWidget);
    expect(keyed('shopping_put'), findsOneWidget);
    expect(editor.read(shoppingListsControllerProvider), isEmpty);
    repo.reject = false;
    await tap(tester, 'shopping_put');
    final id = repo.lists.single.items.single.id;
    final row = keyed('shopping_row_$id');
    expect(row, findsOneWidget);
    repo.reject = true;
    await tester.drag(row, const Offset(-350, 0));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(row, findsOneWidget);
    expect(find.text('Ошибка сохранения'), findsOneWidget);
    repo.reject = false;
    await tester.drag(row, const Offset(-350, 0));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(row, findsNothing);
    expect(repo.lists.single.items, isEmpty);
  });

  testWidgets('a good missing from the catalog is written in by hand',
      (tester) async {
    final editor = await openEditor(tester);

    await tap(tester, 'shopping_open_shelf');
    await tester.enterText(
      keyed('shopping_search'),
      'Айва',
    );
    await tester.pumpAndSettle();
    // Искали и не нашли: название в новый товар уже вписано.
    await tap(tester, 'shopping_new_named');
    await tester.enterText(
      keyed('shopping_new_quantity'),
      '1,5 кг',
    );
    await tap(tester, 'shopping_new_add');

    // На полке он виден сразу, а в закупке — только после кнопки.
    final good = keyed('shopping_good_Айва');
    expect(good, findsOneWidget);
    expect(find.descendant(of: good, matching: find.text('1,5 кг')),
        findsOneWidget);
    expect(editor.read(shoppingListsControllerProvider), isEmpty);
    await tap(tester, 'shopping_put');

    final item =
        editor.read(shoppingListsControllerProvider).single.items.single;
    expect(item.name, 'Айва');
    expect(item.quantity, '1,5 кг');
    expect(item.section, isNotNull);

    await tap(tester, 'shopping_open_shelf');
    await tap(tester, 'shopping_section_${item.section}');
    expect(good, findsOneWidget);
    expect(find.descendant(of: good, matching: find.text('в корзине 1,5 кг')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a section of your own appears with its first good and stays',
      (tester) async {
    final editor = await openEditor(tester);
    final section = OwnShoppingSection.idOf('Сантехника');
    final title = keyed('shopping_new_section_title');

    /// Новый товар [name] в отдел, названный [typed].
    Future<void> add(String name, String typed) async {
      await tap(tester, 'shopping_new');
      await tester.enterText(keyed('shopping_new_name'), name);
      expect(title, findsNothing);
      await tap(tester, 'shopping_new_section');
      await tester.tap(find.text('Новый отдел').last);
      await tester.pumpAndSettle();
      // Без названия отдел не заводится: диалог ждёт.
      await tap(tester, 'shopping_new_add');
      expect(title, findsOneWidget);
      await tester.enterText(title, typed);
      await tap(tester, 'shopping_new_add');
      expect(title, findsNothing);
    }

    await tap(tester, 'shopping_open_shelf');
    await add('Кран шаровой', ' Сантехника ');
    expect(keyed('shopping_section_$section'), findsOneWidget);
    expect(keyed('shopping_good_Кран шаровой'), findsOneWidget);

    // То же название другими буквами второго отдела не заводит, готовый отдел
    // тоже остаётся собой.
    await add('Прокладка', 'сантехника');
    await add('Ряженка', 'молочное');
    expect(find.text('Сантехника'), findsOneWidget);
    await tap(tester, 'shopping_section_$section');
    expect(keyed('shopping_good_Прокладка'), findsOneWidget);
    await tap(tester, 'shopping_put');

    final items = editor.read(shoppingListsControllerProvider).single.items;
    expect({
      for (final item in items) item.name: item.section
    }, {
      'Кран шаровой': section,
      'Прокладка': section,
      'Ряженка': 'dairy',
    });

    // В следующий раз отдел на месте, но полка открывается обычным.
    await tap(tester, 'shopping_open_shelf');
    expect(keyed('shopping_good_Кран шаровой'), findsNothing);
    await tap(tester, 'shopping_section_$section');
    expect(keyed('shopping_good_Кран шаровой'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('the shelf and a new section fit 320 at scale $scale',
        (tester) async {
      await openEditor(tester, size: const Size(320, 700), scale: scale);
      await tap(tester, 'shopping_open_shelf');
      expect(find.text('Товары'), findsOneWidget);
      await tap(tester, 'shopping_new');
      await tap(tester, 'shopping_new_section');
      await tester.dragUntilVisible(
        find.text('Новый отдел').last,
        find.byType(ListView).last,
        const Offset(0, -80),
      );
      await tester.tap(find.text('Новый отдел').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        keyed('shopping_new_section_title'),
        'Всё для ремонта ванной комнаты и кухни на даче',
      );
      await tester.enterText(keyed('shopping_new_name'), 'Смеситель');
      await tap(tester, 'shopping_new_add');
      expect(keyed('shopping_good_Смеситель'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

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
    expect(tester.widget<Text>(itemTotal).data, '15\u00A0₽');
    expect(tester.widget<Text>(shoppingTotal).data, '25\u00A0₽');
    expect(find.text('Итоговая сумма'), findsOneWidget);
    expect(tester.getTopLeft(itemTotal).dy,
        greaterThan(tester.getBottomLeft(priceField).dy));

    await tester.enterText(quantityField, '3,');
    await tester.pumpAndSettle();
    expect(find.text('Укажите число больше нуля'), findsOneWidget);
    expect(tester.widget<Text>(itemTotal).data, '15\u00A0₽');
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
    expect(tester.widget<Text>(dialogTotal).data, '20\u00A0₽');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
    expect(tester.widget<Text>(shoppingTotal).data, '30\u00A0₽');
    expect(tester.takeException(), isNull);
  });
}

class _UnreliableLists implements ShoppingListRepository {
  var reject = true;
  List<ShoppingList> lists = [];
  @override
  Future<List<ShoppingList>> loadLists() async => lists;
  @override
  Future<void> saveLists(List<ShoppingList> rows) async {
    if (reject) throw StateError('full');
    lists = rows;
  }
}
