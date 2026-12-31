import 'dart:math' as math;

import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../../state/finance_month_ledger.dart';
import 'finance_ledger_day.dart';
import 'finance_ledger_head.dart';
import 'ledger_paper.dart';
import 'ledger_rules.dart';

/// Лист бухгалтерской книги: число, доход, расход. Новые дни сверху.
class FinanceLedger extends StatelessWidget {
  const FinanceLedger({
    required this.days,
    required this.emptyText,
    required this.onAdd,
    required this.onEdit,
    this.split = true,
    super.key,
  });

  final List<FinanceDayGroup> days;

  /// Что написано в первой строке, пока записей нет.
  final String emptyText;
  final ValueChanged<FinanceEntryKind> onAdd;
  final ValueChanged<FinanceEntry> onEdit;

  /// Стоят ли доходы и расходы в своих графах. В лимите доходов почти не
  /// бывает, и пустая графа отнимала бы у трат половину ширины.
  final bool split;

  /// Чистые строки под последней записью: книга продолжается.
  static const _blankRows = 2;
  static const _rowHeight = 40.0;

  @override
  Widget build(BuildContext context) => SliverWidthBuilder(
        builder: (width) {
          final aside = math.max(0.0, width - PageColumn.maxWidth);
          final rows = math.max(days.length, 1);
          return SliverPadding(
            padding: EdgeInsets.fromLTRB(12 + aside / 2, 0, 12 + aside / 2, 14),
            sliver: DecoratedSliver(
              decoration: ledgerDecoration(context),
              sliver: SliverList.builder(
                itemCount: 1 + rows + _blankRows,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return FinanceLedgerHead(split: split, onAdd: onAdd);
                  }
                  if (index > rows) return _blank(last: index == rows + 2);
                  if (days.isEmpty) return _empty(context);
                  return FinanceLedgerDay(
                    day: days[index - 1],
                    split: split,
                    onEdit: onEdit,
                  );
                },
              ),
            ),
          );
        },
      );

  Widget _blank({required bool last}) => LedgerRow(
        split: split,
        ruled: !last,
        child: const SizedBox(height: _rowHeight),
      );

  Widget _empty(BuildContext context) => LedgerRow(
        split: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(ledgerDateWidth + 10, 14, 12, 14),
          child: Text(
            emptyText,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ),
      );
}
