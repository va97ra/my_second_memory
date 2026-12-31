import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../navigation/page_navigation.dart';
import '../../state/finance_budget_selectors.dart';
import '../finance_budget_editing.dart';
import '../finance_budget_labels.dart';
import 'finance_budgets_sheet.dart';
import 'finance_card_key.dart';

/// Лимиты под одной клавишей. Полоска на ней — последний заведённый лимит:
/// зелёная, жёлтая или красная, и заглядывать внутрь каждый раз не нужно.
class FinanceBudgetKey extends ConsumerWidget {
  const FinanceBudgetKey({required this.currencyCode, super.key});

  final String currencyCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final latest = ref
        .watch(financeBudgetsOfCurrencyProvider(currencyCode))
        .firstOrNull
        ?.id;
    final progress = latest == null
        ? null
        : ref.watch(financeBudgetProgressProvider(latest));
    return Tooltip(
      message: progress == null
          ? strings.budgetAdd
          : '${progress.budget.name}: '
              '${progress.remainingLabel(strings).toLowerCase()} '
              '${progress.remainingMoney(strings)}',
      child: FinanceCardKey(
        key: const ValueKey('finance_budgets'),
        icon: const Icon(AppIcons.limit),
        label: strings.budget,
        mark: progress == null
            ? null
            : ShareBar(
                share: progress.usedShare,
                color: progress.stateColor,
                height: 4,
              ),
        onTap: () => _open(context, ref, empty: latest == null),
      ),
    );
  }

  /// Пока лимитов нет, показывать в списке нечего: сразу открывается новый.
  Future<void> _open(
    BuildContext context,
    WidgetRef ref, {
    required bool empty,
  }) async {
    if (empty) {
      return editFinanceBudget(context, ref, currencyCode: currencyCode);
    }
    final id = await showFinanceBudgets(context, currencyCode: currencyCode);
    if (id != null && context.mounted) {
      await context.openPage(financeBudgetLocation(id));
    }
  }
}
