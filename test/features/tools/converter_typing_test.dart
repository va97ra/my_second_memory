import 'package:ezhednevnik_v2/src/features/converter/state/converter_typing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String type(String keys, {String from = '1'}) {
    var raw = from;
    var fresh = true;
    for (final key in keys.split('')) {
      raw = converterTyped(raw, key, fresh: fresh);
      fresh = raw == '0';
    }
    return raw;
  }

  test('первая цифра начинает новое число, следующие его продолжают', () {
    expect(type('25'), '25');
    expect(type('0'), '0');
    expect(type('007'), '7');
  });

  test('точка одна, и ноль перед ней ставится сам', () {
    expect(type('.5'), '0.5');
    expect(type('2.5.1'), '2.51');
  });

  test('дробь набирается с целым и без него', () {
    expect(type('3/4'), '3/4');
    expect(type('1 1/2'), '1 1/2');
    expect(type('/'), '1');
    expect(type('3//4'), '3/4');
  });

  test('стирание доходит до нуля, знак ставится и снимается', () {
    expect(converterTyped('25', 'backspace', fresh: false), '2');
    expect(converterTyped('2', 'backspace', fresh: false), '0');
    expect(converterTyped('-2', 'backspace', fresh: false), '0');
    expect(converterTyped('12', '±', fresh: true), '-12');
    expect(converterTyped('-12', '±', fresh: false), '12');
    expect(converterTyped('12', 'C', fresh: false), '0');
  });
}
