import 'package:ez_domain/ez_domain.dart';

/// Пустая закупка, которую открыли кнопкой «Новая закупка». В хранилище она
/// попадает с первой правкой: открыть и закрыть — значит ничего не завести.
ShoppingList blankShoppingList(DateTime now) => ShoppingList(
      id: now.microsecondsSinceEpoch.toString(),
      createdAt: now,
      updatedAt: now,
    );

/// Строки из набранного. Если количество не написано, берётся прошлое из
/// каталога: молоко, которое берут по два пакета, и встанет «×2».
List<ShoppingItem> shoppingItemsFrom(
  Iterable<ShoppingInputLine> lines, {
  required ShoppingCatalog catalog,
  required DateTime now,
  String? section,
}) {
  var index = 0;
  return [
    for (final line in lines)
      ShoppingItem(
        id: '${now.microsecondsSinceEpoch}_${index++}',
        name: line.name,
        quantity: line.quantity.isNotEmpty
            ? line.quantity
            : catalog.entryFor(line.name)?.quantity ?? '',
        section: section ?? catalog.entryFor(line.name)?.section,
        createdAt: now,
      ),
  ];
}

/// Названия, которые уже есть в закупке: каталог их не предлагает.
Set<String> shoppingNamesIn(ShoppingList list) =>
    {for (final item in list.items) shoppingNameKey(item.name)};
