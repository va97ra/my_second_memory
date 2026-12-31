import 'package:decimal/decimal.dart';

import 'finance_entry.dart';

/// Расход по одной категории: сколько и какая это часть всех расходов.
class FinanceCategoryTotal {
  const FinanceCategoryTotal._({
    required this.name,
    required this.amount,
    required this.share,
  });

  /// На что потрачено в [entries], крупное сверху. Доходы не считаются.
  /// Валюта у операций должна быть одна.
  static List<FinanceCategoryTotal> expensesOf(
    Iterable<FinanceEntry> entries,
  ) {
    final byCategory = <String, Decimal>{};
    var total = Decimal.zero;
    for (final entry in entries) {
      if (entry.kind != FinanceEntryKind.expense) continue;
      final amount = Decimal.parse(entry.amount);
      total += amount;
      byCategory.update(
        entry.category,
        (sum) => sum + amount,
        ifAbsent: () => amount,
      );
    }
    final totals = <FinanceCategoryTotal>[
      for (final MapEntry(key: name, value: amount) in byCategory.entries)
        FinanceCategoryTotal._(
          name: name,
          amount: amount,
          share: total == Decimal.zero ? 0 : (amount / total).toDouble(),
        ),
    ]..sort((left, right) => right.amount.compareTo(left.amount));
    return List.unmodifiable(totals);
  }

  final String name;
  final Decimal amount;

  /// Часть всех расходов, от нуля до единицы.
  final double share;
}
