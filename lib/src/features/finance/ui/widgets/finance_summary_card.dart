import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'finance_balance_row.dart';
import 'finance_category_totals.dart';
import 'ledger_paper.dart';
import 'ledger_rules.dart';
import 'ledger_total.dart';

/// Итог месяца: крупно остаток, под двойной чертой доход и расход и на что он
/// ушёл.
class FinanceSummaryCard extends StatelessWidget {
  const FinanceSummaryCard({
    required this.summary,
    required this.categories,
    required this.currencyCode,
    this.heading,
    this.balanceLabel,
    this.trailing,
    this.keys = const [],
    super.key,
  });

  final FinanceSummary summary;
  final List<FinanceCategoryTotal> categories;
  final String currencyCode;

  /// Чей это итог, если рядом стоят несколько: месяц и валюта.
  final String? heading;
  final String? balanceLabel;

  /// Правый верхний угол: валюта журнала и конвертер.
  final Widget? trailing;

  /// Клавиши рядом с остатком: лимит, чек.
  final List<Widget> keys;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return LedgerPaper(
      key: const ValueKey('finance_summary_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (heading case final heading?)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(heading, style: theme.textTheme.titleMedium),
                  ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 34),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          balanceLabel ?? strings.balance,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (trailing case final trailing?) trailing,
                    ],
                  ),
                ),
                FinanceBalanceRow(balance: _balance(context), keys: keys),
              ],
            ),
          ),
          const LedgerDoubleRule(),
          LedgerRow(
            date: false,
            ruled: categories.isNotEmpty,
            child: Row(
              children: [
                for (final (income, amount) in [
                  (true, summary.income),
                  (false, summary.expense),
                ])
                  Expanded(
                    child: LedgerTotal(
                      income: income,
                      amount: amount.toString(),
                      currencyCode: currencyCode,
                    ),
                  ),
              ],
            ),
          ),
          if (categories.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: FinanceCategoryTotals(
                key: const ValueKey('finance_month_categories'),
                categories: categories,
                currencyCode: currencyCode,
              ),
            ),
        ],
      ),
    );
  }

  Widget _balance(BuildContext context) {
    final strings = AppStrings.of(context);
    return CountUp(
      key: const ValueKey('finance_balance'),
      value: summary.balance.toDouble(),
      exact: strings.money(summary.balance.toString(), currencyCode),
      format: (value) => strings.money('$value', currencyCode),
      style: Theme.of(context).textTheme.displaySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 38,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
            height: 1.15,
          ),
    );
  }
}
