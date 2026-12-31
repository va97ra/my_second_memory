import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/finance_budget_selectors.dart';
import '../finance_budget_editing.dart';
import 'finance_budget_row.dart';
import 'ledger_paper.dart';
import 'ledger_rules.dart';

/// Лист с лимитами этой валюты. Возвращает тот, который решили открыть.
Future<String?> showFinanceBudgets(
  BuildContext context, {
  required String currencyCode,
}) =>
    showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => FinanceBudgetsSheet(currencyCode: currencyCode),
    );

class FinanceBudgetsSheet extends ConsumerWidget {
  const FinanceBudgetsSheet({required this.currencyCode, super.key});

  final String currencyCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final budgets = ref.watch(financeBudgetsOfCurrencyProvider(currencyCode));
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Text(
              strings.budgets,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            LedgerPaper(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, budget) in budgets.indexed)
                    LedgerRow(
                      date: false,
                      split: false,
                      ruled: index < budgets.length - 1,
                      child: FinanceBudgetRow(
                        budgetId: budget.id,
                        onTap: () => Navigator.of(context).pop(budget.id),
                      ),
                    ),
                ],
              ),
            ),
            FilledButton.icon(
              key: const ValueKey('finance_budget_add'),
              onPressed: () =>
                  editFinanceBudget(context, ref, currencyCode: currencyCode),
              icon: const Icon(AppIcons.add),
              label: Text(strings.budgetAdd),
            ),
          ],
        ),
      ),
    );
  }
}
