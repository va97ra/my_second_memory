import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../../state/finance_month_ledger.dart';
import 'finance_entry_line.dart';
import 'ledger_date.dart';
import 'ledger_rules.dart';

/// День книги: число слева, записи в своих графах.
class FinanceLedgerDay extends StatelessWidget {
  const FinanceLedgerDay({
    required this.day,
    required this.split,
    required this.onEdit,
    super.key,
  });

  final FinanceDayGroup day;
  final bool split;
  final ValueChanged<FinanceEntry> onEdit;

  @override
  Widget build(BuildContext context) => LedgerRow(
        split: split,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LedgerDate(day.date),
            if (split) ...[
              Expanded(child: _column(day.incomes)),
              Expanded(child: _column(day.expenses)),
            ] else
              Expanded(child: _column([...day.incomes, ...day.expenses])),
          ],
        ),
      );

  Widget _column(List<FinanceEntry> entries) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, entry) in entries.indexed)
            LedgerRow(
              date: false,
              split: false,
              // Под последней черту проводит уже сам день.
              ruled: index < entries.length - 1,
              child: FinanceEntryLine(entryId: entry.id, onEdit: onEdit),
            ),
        ],
      );
}
