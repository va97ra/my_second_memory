import 'package:ez_domain/ez_domain.dart';

import 'shopping_picks_controller.dart';

/// Пустая закупка, которую открыли кнопкой «Новая закупка». В хранилище она
/// попадает с первой правкой: открыть и закрыть — значит ничего не завести.
ShoppingList blankShoppingList(DateTime now) => ShoppingList(
      id: now.microsecondsSinceEpoch.toString(),
      createdAt: now,
      updatedAt: now,
    );

/// Строки закупки из выбранного на полке.
List<ShoppingItem> shoppingItemsFrom(
  Iterable<ShoppingPick> picks, {
  required ShoppingCatalog catalog,
  required DateTime now,
}) =>
    [
      for (final (index, pick) in picks.indexed)
        ShoppingItem(
          id: '${now.microsecondsSinceEpoch}_$index',
          name: pick.name,
          quantity: pick.quantity,
          section: pick.section ?? catalog.entryFor(pick.name)?.section,
          createdAt: now,
        ),
    ];
