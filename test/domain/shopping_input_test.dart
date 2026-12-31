import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_test/flutter_test.dart';

List<(String, String)> _parse(String raw) => [
      for (final line in parseShoppingInput(raw)) (line.name, line.quantity),
    ];

void main() {
  test('a number at the end becomes the quantity', () {
    expect(_parse('молоко 2'), [('молоко', '2')]);
    expect(_parse('Яйца 10 шт'), [('Яйца', '10 шт')]);
    expect(_parse('вода 5 л'), [('вода', '5 л')]);
    expect(_parse('хлеб ×2'), [('хлеб', '2')]);
    expect(_parse('сыр 1,5 кг'), [('сыр', '1,5 кг')]);
  });

  test('several goods are split by comma, semicolon and new line', () {
    expect(_parse('хлеб, молоко 2; яйца 10 шт\nкофе'), [
      ('хлеб', ''),
      ('молоко', '2'),
      ('яйца', '10 шт'),
      ('кофе', ''),
    ]);
  });

  test('a comma inside a number does not split the good', () {
    expect(_parse('Молоко 3,2%'), [('Молоко 3,2%', '')]);
  });

  test('a name glued to a digit keeps its digit', () {
    expect(_parse('Яйца С0'), [('Яйца С0', '')]);
    expect(_parse('Батарейки AA'), [('Батарейки AA', '')]);
  });

  test('empty pieces are dropped', () {
    expect(_parse(' , ;\n'), isEmpty);
  });

  test('a bare number reads as times, a unit as written', () {
    expect(shoppingQuantityLabel('2'), '×2');
    expect(shoppingQuantityLabel('10 шт'), '10 шт');
    expect(shoppingQuantityLabel(''), '');
  });

  test('the keys step by what the unit is sold in', () {
    expect(shoppingQuantityStep('1', up: true), '2');
    expect(shoppingQuantityStep('', up: true), '2');
    expect(shoppingQuantityStep('10 шт', up: true), '11 шт');
    expect(shoppingQuantityStep('500г', up: true), '600г');
    expect(shoppingQuantityStep('1 кг', up: true), '1,5 кг');
    expect(shoppingQuantityStep('1 kg', up: true), '1.5 kg');
    expect(shoppingQuantityStep('1,5 кг', up: false), '1 кг');
    expect(shoppingQuantityStep('1', up: false), isNull);
    expect(shoppingQuantityStep('100 мл', up: false), isNull);
    expect(shoppingQuantityStep('пара', up: true), 'пара');
    expect(shoppingQuantityStep('пара', up: false), isNull);
  });

  test('quantities add up only in the same unit', () {
    expect(shoppingQuantitySum('', '2'), '3');
    expect(shoppingQuantitySum('1,5 кг', '0.5 КГ'), '2 кг');
    expect(shoppingQuantitySum('2 шт.', '3 шт'), '5 шт.');
    expect(shoppingQuantitySum('1 кг', '2'), isNull);
    expect(shoppingQuantitySum('пара', '2'), isNull);
  });
}
