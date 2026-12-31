import 'package:decimal/decimal.dart';

import 'finance_budget.dart';
import 'finance_category_total.dart';
import 'finance_entry.dart';
import 'finance_summary.dart';

/// Сколько из лимита потрачено, на что и сколько осталось.
class FinanceBudgetProgress {
  const FinanceBudgetProgress._({
    required this.budget,
    required this.entries,
    required this.spent,
    required this.returned,
    required this.categories,
  });

  /// [entries] — операции, привязанные к лимиту. Чужая валюта отсеивается:
  /// складывать её с лимитом не по чему.
  factory FinanceBudgetProgress.of(
    FinanceBudget budget,
    Iterable<FinanceEntry> entries,
  ) {
    final counted = [
      for (final entry in entries)
        if (entry.currencyCode == budget.currencyCode) entry,
    ];
    final summary = FinanceSummary.forEntries(counted);
    return FinanceBudgetProgress._(
      budget: budget,
      entries: List.unmodifiable(counted),
      spent: summary.expense,
      returned: summary.income,
      categories: FinanceCategoryTotal.expensesOf(counted),
    );
  }

  final FinanceBudget budget;

  /// Операции, вошедшие в счёт, в порядке журнала.
  final List<FinanceEntry> entries;

  /// Все расходы по лимиту.
  final Decimal spent;

  /// Вернувшееся: доходы, привязанные к лимиту, — возврат билета, доля
  /// попутчика. Они возвращают деньги в запас.
  final Decimal returned;

  /// На что потрачено, крупное сверху.
  final List<FinanceCategoryTotal> categories;

  Decimal get limit => Decimal.parse(budget.amount);

  /// Занято из лимита: потраченное без вернувшегося. Вернулось больше, чем
  /// потрачено, — занято ничего.
  Decimal get used {
    final net = spent - returned;
    return net < Decimal.zero ? Decimal.zero : net;
  }

  /// Сколько осталось; меньше нуля — перерасход.
  Decimal get remaining => limit - spent + returned;

  bool get isOverspent => remaining < Decimal.zero;

  bool get hasReturns => returned > Decimal.zero;

  /// Занятая часть лимита для полосы, от нуля до единицы.
  double get usedShare {
    if (used >= limit) return 1;
    return (used / limit).toDouble();
  }
}
