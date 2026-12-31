import '../finance/finance_category_total.dart';
import '../finance/finance_entry.dart';
import '../finance/finance_summary.dart';

typedef SearchMonthTotal = ({
  DateTime month,
  String currency,
  List<FinanceEntry> entries,
  FinanceSummary summary,
  List<FinanceCategoryTotal> categories,
});

/// Результат месяца только по найденным операциям, без входящего остатка.
/// Покупки уже учтены в журнале, повторно стоимость товаров не прибавляем.
List<SearchMonthTotal> searchMonthlyTotals(Iterable<FinanceEntry> entries) {
  final groups = <(DateTime, String), List<FinanceEntry>>{};
  for (final entry in entries) {
    final day = entry.occurredOn;
    final key = (DateTime(day.year, day.month), entry.currencyCode);
    (groups[key] ??= []).add(entry);
  }
  return [
    for (final group in groups.entries)
      (
        month: group.key.$1,
        currency: group.key.$2,
        entries: List.unmodifiable(group.value),
        summary: FinanceSummary.forEntries(group.value),
        categories: FinanceCategoryTotal.expensesOf(group.value),
      ),
  ]..sort((a, b) {
      final byMonth = b.month.compareTo(a.month);
      return byMonth != 0 ? byMonth : a.currency.compareTo(b.currency);
    });
}
