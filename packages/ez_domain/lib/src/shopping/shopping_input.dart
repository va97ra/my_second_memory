import 'package:decimal/decimal.dart';

/// Ключ товара: одно и то же название, набранное с другой буквы или с
/// пробелом на конце, — тот же товар.
String shoppingNameKey(String name) => name.trim().toLowerCase();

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
  final amount = _quantityParts(text)?.amount;
  return amount != null && amount > Decimal.zero ? amount : null;
}

/// Количество после клавиши «+» или «−»: 1 → 2, 500 г → 600 г, 1 кг → 1,5 кг.
///
/// `null` — дошли до нуля, товар больше не берут. Написанное словами («пара»)
/// прибавлять не к чему: «+» его не меняет, «−» убирает.
String? shoppingQuantityStep(String text, {required bool up}) {
  final parts = _quantityParts(text);
  if (parts == null) return up ? text : null;
  final step = switch (_unitKey(parts.unit)) {
    'г' || 'гр' || 'мл' || 'g' || 'ml' => Decimal.fromInt(100),
    'кг' || 'kg' => Decimal.parse('0.5'),
    _ => Decimal.one,
  };
  final amount = up ? parts.amount + step : parts.amount - step;
  return amount > Decimal.zero ? _quantityText(amount, parts.unit) : null;
}

/// Сколько всего, если к [first] добавить [second]. `null` — в разных единицах
/// или словами: складывать нечего.
String? shoppingQuantitySum(String first, String second) {
  final a = _quantityParts(first);
  final b = _quantityParts(second);
  if (a == null || b == null || _unitKey(a.unit) != _unitKey(b.unit)) {
    return null;
  }
  return _quantityText(a.amount + b.amount, a.unit);
}

/// Число и всё, что написано после него, вместе с пробелом: «10 шт».
({Decimal amount, String unit})? _quantityParts(String text) {
  final quantity = text.trim();
  if (quantity.isEmpty) return (amount: Decimal.one, unit: '');
  final match = _pricedQuantity.firstMatch(quantity);
  if (match == null) return null;
  return (
    amount: Decimal.parse(match.group(1)!.replaceAll(',', '.')),
    unit: match.group(2) ?? '',
  );
}

String _unitKey(String unit) => unit.trim().toLowerCase().replaceAll('.', '');

/// По-русски дробь пишут через запятую, рядом с латинской единицей — точкой.
String _quantityText(Decimal amount, String unit) {
  final number = '$amount';
  final latin = RegExp('[a-zA-Z]').hasMatch(unit);
  return '${latin ? number : number.replaceAll('.', ',')}$unit';
}

final _pricedQuantity = RegExp(
  '^($_number)(' r'\s*[\p{L}]+(?:\.?\s+[\p{L}]+)*\.?)?$',
  unicode: true,
);

final _trailingQuantity = RegExp(
  r'^(.*\S)\s+(?:[x×х*]\s*)?'
  '($_number'
  r'(?:\s*(?:шт|кг|гр|г|мл|л|уп|упак|пач|бут|бан|м|pcs|kg|g|ml|l))?)\.?$',
  caseSensitive: false,
  unicode: true,
);
