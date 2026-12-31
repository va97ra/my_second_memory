import '../format/currency_mark.dart';
import 'app_strings.dart';

extension MoneyStrings on AppStrings {
  /// Сумма для чтения: «461 ₽», «12 400,50 ₽», «−1 500 ₽».
  ///
  /// [amount] — число с точкой, как оно лежит в данных. Копейки пишутся двумя
  /// цифрами, круглая сумма — без них. Разряды по-русски разделяет
  /// неразрывный пробел: сумма не рвётся между строками.
  String money(String amount, String currencyCode) {
    final negative = amount.startsWith('-');
    final [whole, ...rest] =
        (negative ? amount.substring(1) : amount).split('.');
    final grouped = whole.replaceAllMapped(
      RegExp(r'\d(?=(?:\d{3})+$)'),
      (match) => '${match[0]}${isRu ? '\u00A0' : ','}',
    );
    final fraction = rest.isEmpty
        ? ''
        : '${isRu ? ',' : '.'}${rest.single.padRight(2, '0')}';
    return '${negative ? '−' : ''}$grouped$fraction\u00A0'
        '${currencyMark(currencyCode)}';
  }
}
