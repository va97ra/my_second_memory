import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../state/finance_month_ledger.dart';
import 'finance_ledger_day.dart';
import 'finance_ledger_head.dart';
import 'finance_summary_card.dart';
import 'ledger_paper.dart';

/// Выписка за месяц: итог найденных операций и сами они под ним.
class FinanceFoundMonth extends StatelessWidget {
  const FinanceFoundMonth({
    super.key,
    required this.month,
    required this.onEdit,
  });

  final SearchMonthTotal month;
  final ValueChanged<FinanceEntry> onEdit;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final name = DateFormat.yMMMM(locale).format(month.month);
    return PageColumn(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 2, 12, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            FinanceSummaryCard(
              heading: '${toBeginningOfSentenceCase(name)} · ${month.currency}',
              balanceLabel: AppStrings.of(context).searchNet,
              currencyCode: month.currency,
              summary: month.summary,
              categories: month.categories,
            ),
            LedgerPaper(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const FinanceLedgerHead(split: true),
                  for (final day in FinanceDayGroup.fromEntries(month.entries))
                    FinanceLedgerDay(day: day, split: true, onEdit: onEdit),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
