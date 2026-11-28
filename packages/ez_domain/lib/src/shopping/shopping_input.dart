import 'package:decimal/decimal.dart';

/// Строка закупки, разобранная из того, что набрал человек.
class ShoppingInputLine {
  const ShoppingInputLine({required this.name, this.quantity = ''});

  final String name;
  final String quantity;
}

/// Разбирает набранное в строки закупки.
///
/// Несколько товаров разделяются переводом строки, точкой с запятой или
/// запятой — но не запятой внутри числа: «молоко 3,2%» остаётся одним
/// товаром. Число в конце уходит в количество: «молоко 2», «яйца 10 шт»,
/// «вода 5 л», «хлеб ×2».
List<ShoppingInputLine> parseShoppingInput(String raw) {
  final lines = <ShoppingInputLine>[];
  for (final part in raw.split(_separator)) {
    final text = part.trim();
    if (text.isEmpty) continue;
    final match = _trailingQuantity.firstMatch(text);
    if (match == null) {
      lines.add(ShoppingInputLine(name: text));
      continue;
    }
    lines.add(ShoppingInputLine(
      name: match.group(1)!.trim(),
      quantity: match.group(2)!.replaceAll(RegExp(r'\s+'), ' ').trim(),
    ));
  }
  return lines;
}

/// Количество для показа: голое число читается как «×2», остальное — как
/// написано.
String shoppingQuantityLabel(String quantity) =>
    _bareNumber.hasMatch(quantity) ? '×$quantity' : quantity;

final _separator = RegExp(r'[;\n]|,(?!\d)');

const _number = r'\d+(?:[.,]\d+)?';
final _bareNumber = RegExp('^$_number\$');

/// Пустое количество означает одну единицу. После числа может быть единица
/// измерения, например «3 шт» или «1,5 кг».
Decimal? shoppingQuantityAmount(String text) {
  final quantity = text.trim();
  if (quantity.isEmpty) return Decimal.one;
  final number = _pricedQuantity.firstMatch(quantity)?.group(1);
  if (number == null) return null;
  final amount = Decimal.parse(number.replaceAll(',', '.'));
  return amount > Decimal.zero ? amount : null;
}

final _pricedQuantity = RegExp(
  '^($_number)(?:' r'\s*[\p{L}]+(?:\.?\s+[\p{L}]+)*\.?)?$',
  unicode: true,
);

final _trailingQuantity = RegExp(
  r'^(.*\S)\s+(?:[x×х*]\s*)?'
  '($_number'
  r'(?:\s*(?:шт|кг|гр|г|мл|л|уп|упак|пач|бут|бан|м|pcs|kg|g|ml|l))?)\.?$',
  caseSensitive: false,
  unicode: true,
);
