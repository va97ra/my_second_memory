import 'package:decimal/decimal.dart';

import 'finance_entry.dart';

/// Траты месяца против прошлого.
class FinanceSpendingChange {
  const FinanceSpendingChange._(this._difference);

  /// `null` — сравнивать не с чем: в прошлом месяце трат не было или
  /// [month] ещё не начался.
  ///
  /// Идущий месяц сравнивается с той же частью прошлого, а не с целым:
  /// десятого числа трат всегда меньше, чем за весь прошлый месяц. Валюта у
  /// операций должна быть одна.
  static FinanceSpendingChange? of(
    Iterable<FinanceEntry> entries, {
    required DateTime month,
    required DateTime today,
  }) {
    final start = DateTime(month.year, month.month);
    if (start.isAfter(today)) return null;
    final running = start.year == today.year && start.month == today.month;
    final lastDay = running ? today.day : 31;
    final previous = DateTime(start.year, start.month - 1);
    final next = DateTime(start.year, start.month + 1);
    var now = Decimal.zero;
    var before = Decimal.zero;
    for (final entry in entries) {
      final date = entry.occurredOn;
      if (entry.kind != FinanceEntryKind.expense ||
          date.day > lastDay ||
          date.isBefore(previous) ||
          !date.isBefore(next)) {
        continue;
      }
      final amount = Decimal.parse(entry.amount);
      date.isBefore(start) ? before += amount : now += amount;
    }
    return before == Decimal.zero
        ? null
        : FinanceSpendingChange._((now - before).round());
  }

  /// Без копеек: сравнение отвечает «насколько», а не «сколько ровно».
  final Decimal _difference;

  bool get isSame => _difference == Decimal.zero;
  bool get isMore => _difference > Decimal.zero;

  /// На сколько больше или меньше, без знака.
  String get amount => _difference.abs().toString();
}
