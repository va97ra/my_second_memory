import 'package:ez_core/ez_core.dart';
import 'package:ezhednevnik_v2/src/features/finance/state/finance_currencies.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every finance currency has a name in both languages', () {
    for (final locale in AppStrings.supportedLocales) {
      final strings = AppStrings(locale);
      for (final code in financeCurrencyCodes) {
        expect(
          strings.currencyName(code),
          isNot(code),
          reason: '$code has no name in ${locale.languageCode}',
        );
      }
    }
  });

  test('the list shows the code and the name', () {
    final strings = AppStrings(const Locale('ru'));

    expect(strings.currencyLabel('USD'), 'USD — Доллар США');
    expect(strings.currencyLabel('XYZ'), 'XYZ');
  });
}
