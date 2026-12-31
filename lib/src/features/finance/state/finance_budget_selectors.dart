import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'finance_budgets_controller.dart';
import 'finance_controller.dart';

/// Лимиты одной валюты, новые сверху: журналы валют независимы, и лимит в
/// долларах рядом с рублёвым журналом только путал бы.
final financeBudgetsOfCurrencyProvider =
    Provider.family<List<FinanceBudget>, String>((ref, currencyCode) {
  return [
    for (final budget in ref.watch(financeBudgetsControllerProvider))
      if (budget.currencyCode == currencyCode) budget,
  ];
});

/// Операции по лимитам: журнал проходится один раз, а не на каждый лимит.
final _entriesByBudgetProvider =
    Provider<Map<String, List<FinanceEntry>>>((ref) {
  final byBudget = <String, List<FinanceEntry>>{};
  for (final entry in ref.watch(financeControllerProvider)) {
    final budgetId = entry.budgetId;
    if (budgetId != null) (byBudget[budgetId] ??= []).add(entry);
  }
  return byBudget;
});

/// Сколько потрачено и осталось по лимиту; `null` — такого лимита нет.
final financeBudgetProgressProvider =
    Provider.family<FinanceBudgetProgress?, String>((ref, id) {
  final budget = ref
      .watch(financeBudgetsControllerProvider)
      .where((budget) => budget.id == id)
      .firstOrNull;
  if (budget == null) return null;
  return FinanceBudgetProgress.of(
    budget,
    ref.watch(_entriesByBudgetProvider)[id] ?? const [],
  );
});
