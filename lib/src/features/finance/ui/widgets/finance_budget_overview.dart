import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../finance_budget_labels.dart';
import 'finance_summary_value.dart';
import 'ledger_paper.dart';

/// Главное о лимите: крупно остаток, под ним из чего он сложился.
class FinanceBudgetOverview extends StatelessWidget {
  const FinanceBudgetOverview({required this.progress, super.key});

  final FinanceBudgetProgress progress;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return LedgerPaper(
      key: const ValueKey('finance_budget_overview'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              progress.remainingLabel(strings),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                progress.remainingMoney(strings),
                key: const ValueKey('finance_budget_remaining'),
                style: theme.textTheme.displaySmall?.copyWith(
                  color: legibleOn(
                    progress.stateColor,
                    paperColorOf(context),
                    ratio: 3,
                  ),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 12),
            ShareBar(
              share: progress.usedShare,
              color: progress.stateColor,
              height: 10,
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (label, amount) in [
                  (strings.budgetAllocated, progress.limit),
                  (strings.budgetSpent, progress.spent),
                  if (progress.hasReturns)
                    (strings.budgetReturned, progress.returned),
                ])
                  Expanded(
                    child: FinanceSummaryValue(
                      label: label,
                      value: amount.toString(),
                      color: scheme.onSurface,
                      currencyCode: progress.budget.currencyCode,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
