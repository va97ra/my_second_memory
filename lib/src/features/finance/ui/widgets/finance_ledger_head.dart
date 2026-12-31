import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'ledger_rules.dart';

/// Шапка книги. Запись заводят клавишей над той графой, куда она ляжет: плюс
/// над доходом, минус над расходом.
class FinanceLedgerHead extends StatelessWidget {
  const FinanceLedgerHead({
    required this.split,
    this.onAdd,
    super.key,
  });

  /// Есть ли графа доходов: в лимите записывают только траты.
  final bool split;

  /// Без него это выписка: дописывать в неё нечего.
  final ValueChanged<FinanceEntryKind>? onAdd;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LedgerRow(
            split: split,
            ruled: false,
            child: Row(
              children: [
                const SizedBox(width: ledgerDateWidth),
                if (split) Expanded(child: _column(context, _income)),
                Expanded(child: _column(context, _expense)),
              ],
            ),
          ),
          const LedgerDoubleRule(),
        ],
      );

  static const _income = FinanceEntryKind.income;
  static const _expense = FinanceEntryKind.expense;

  Widget _column(BuildContext context, FinanceEntryKind kind) {
    final strings = AppStrings.of(context);
    final income = kind == _income;
    final color = income ? AppPalette.income : AppPalette.expense;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 7, 6),
      child: Row(
        spacing: 6,
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                income ? strings.income : strings.expense,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          if (onAdd case final onAdd?)
            Tooltip(
              message: income ? strings.addIncome : strings.addExpense,
              child: SizedBox.square(
                dimension: 44,
                child: KeycapButton(
                  key: ValueKey(
                    income ? 'finance_add_income' : 'finance_add_expense',
                  ),
                  face: color,
                  keyboard: true,
                  feel: PressFeel.coin,
                  onTap: () => onAdd(kind),
                  child: Icon(
                    income ? AppIcons.add : AppIcons.remove,
                    size: 22,
                    color: readableInkOn(color),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
