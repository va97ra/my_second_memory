import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/finance_budget_selectors.dart';
import '../finance_budget_labels.dart';
import 'finance_name_amount.dart';

/// Лимит строкой: название, сколько осталось и полоса.
class FinanceBudgetRow extends ConsumerWidget {
  const FinanceBudgetRow({
    required this.budgetId,
    required this.onTap,
    super.key,
  });

  final String budgetId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(financeBudgetProgressProvider(budgetId));
    if (progress == null) return const SizedBox.shrink();
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final currency = progress.budget.currencyCode;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return NotebookPressable(
      key: ValueKey('finance_budget_$budgetId'),
      onTap: onTap,
      keyboard: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FinanceNameAmount(
              name: progress.budget.name,
              amount: progress.remainingMoney(strings),
            ),
            const SizedBox(height: 2),
            FinanceNameAmount(
              name: [
                strings.budgetSpentOf(
                  strings.money(progress.spent.toString(), currency),
                  strings.money(progress.limit.toString(), currency),
                ),
                if (progress.hasReturns)
                  strings.budgetReturnedBack(
                    strings.money(progress.returned.toString(), currency),
                  ),
              ].join(' · '),
              nameStyle: muted,
              amount: progress.remainingLabel(strings),
              // Цвет полосы повторяет слово: «перерасход» видно и без него.
              amountStyle: progress.isOverspent
                  ? muted?.copyWith(
                      color: legibleOn(
                        progress.stateColor,
                        paperColorOf(context),
                      ),
                      fontWeight: FontWeight.w700,
                    )
                  : muted,
            ),
            const SizedBox(height: 8),
            ShareBar(share: progress.usedShare, color: progress.stateColor),
          ],
        ),
      ),
    );
  }
}
