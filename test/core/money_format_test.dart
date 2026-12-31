import 'package:ez_core/ez_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('money is written the way the language writes it', () {
    final ru = AppStrings(const Locale('ru'));
    expect(ru.money('461', 'RUB'), '461\u00A0₽');
    expect(ru.money('12400.5', 'RUB'), '12\u00A0400,50\u00A0₽');
    expect(ru.money('100000', 'RUB'), '100\u00A0000\u00A0₽');
    expect(ru.money('-1500', 'RUB'), '−1\u00A0500\u00A0₽');
    // Точнее копейки ничего не отбрасывается.
    expect(ru.money('0.1234', 'USD'), '0,1234\u00A0\$');

    final en = AppStrings(const Locale('en'));
    expect(en.money('1234567.5', 'USD'), '1,234,567.50\u00A0\$');
  });
}
