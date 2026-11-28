import 'money_amount.dart';

/// Данные покупки из QR кассового чека ФНС.
final class FinanceReceipt {
  const FinanceReceipt._(this.fiscalKey, this.amount, this.occurredOn);

  static const currencyCode = 'RUB';
  static final _timestamp =
      RegExp(r'^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})?$');
  static final _fiscalNumber = RegExp(r'^\d{1,20}$');
  static final _price = RegExp(r'^\d{1,12}\.\d{2}$');

  final String fiscalKey;
  final String amount;
  final DateTime occurredOn;

  static FinanceReceipt? tryParse(String text) {
    final fields = <String, String>{};
    for (final pair in text.trim().split('&')) {
      final parts = pair.split('=');
      if (parts.length != 2 || fields.containsKey(parts.first)) return null;
      fields[parts.first] = parts.last;
    }
    final date = _readDate(fields['t'] ?? '');
    final sum = fields['s'] ?? '';
    final register = _readFiscalNumber(fields['fn']);
    final document = _readFiscalNumber(fields['i']);
    if (fields.length != 6 ||
        fields['n'] != '1' ||
        date == null ||
        register == null ||
        document == null ||
        _readFiscalNumber(fields['fp']) == null ||
        !_price.hasMatch(sum)) {
      return null;
    }
    final amount = tryNormalizedMoneyAmount(sum);
    if (amount == null) return null;
    return FinanceReceipt._('$register:$document', amount, date);
  }

  static String? _readFiscalNumber(String? value) {
    if (value == null || !_fiscalNumber.hasMatch(value)) return null;
    final normalized = value.replaceFirst(RegExp(r'^0+'), '');
    return normalized.isEmpty ? null : normalized;
  }

  static DateTime? _readDate(String value) {
    final match = _timestamp.firstMatch(value);
    if (match == null) return null;
    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    final hour = int.parse(match[4]!);
    final minute = int.parse(match[5]!);
    final second = int.parse(match[6] ?? '0');
    final date = DateTime(year, month, day);
    if (year < 2000 ||
        date.year != year ||
        date.month != month ||
        date.day != day ||
        hour > 23 ||
        minute > 59 ||
        second > 59) {
      return null;
    }
    return date;
  }
}
