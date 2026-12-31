import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/finance_controller.dart';
import '../../state/finance_budgets_controller.dart';
import 'finance_loading.dart';
import '../../state/finance_preferences.dart';
import '../finance_entry_editing.dart';
import 'finance_budget_key.dart';
import 'finance_ledger.dart';
import 'finance_ledger_currency.dart';
import 'finance_receipt_button.dart';
import 'finance_summary_card.dart';

/// Открытый месяц: итог с лимитом и чеком, под ним сама книга.
class FinanceMonthView extends ConsumerWidget {
  const FinanceMonthView({super.key, this.header});

  /// Шапка месяца, если она листается вместе со страницей.
  final Widget? header;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(financeEntriesLoadProvider);
    final budgets = ref.watch(financeBudgetsLoadProvider);
    final currency = ref.watch(financeCurrencyProvider);
    final ledger = ref.watch(financeMonthLedgerProvider);
    return CustomScrollView(
      key: const ValueKey('finance_scroll'),
      slivers: [
        if (header case final header?)
          SliverToBoxAdapter(child: PageColumn(child: header)),
        if (entries.isLoading || entries.hasError)
          const SliverToBoxAdapter(child: FinanceLoading(budgets: false))
        else ...[
          if (budgets.hasError)
            const SliverToBoxAdapter(child: FinanceLoading(budgets: true)),
          SliverToBoxAdapter(
            child: PageColumn(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
                child: FinanceSummaryCard(
                  summary: ledger.summary,
                  categories: ledger.categories,
                  currencyCode: currency,
                  trailing: FinanceLedgerCurrency(currency: currency),
                  keys: [
                    if (!budgets.isLoading && !budgets.hasError)
                      FinanceBudgetKey(currencyCode: currency),
                    const FinanceReceiptButton(),
                  ],
                ),
              ),
            ),
          ),
          FinanceLedger(
            days: ledger.days,
            emptyText: AppStrings.of(context).financeEmptyMonth,
            onAdd: (kind) => _add(context, ref, kind),
            onEdit: (entry) => _edit(context, ref, entry),
          ),
        ],
      ],
    );
  }

  /// Новая операция открывается днём показанного месяца, а не сегодняшним:
  /// листают в прошлый месяц затем, чтобы дописать забытое.
  Future<void> _add(
    BuildContext context,
    WidgetRef ref,
    FinanceEntryKind kind,
  ) async {
    final month = ref.read(financeMonthProvider.notifier);
    final entry = await addFinanceEntry(
      context,
      ref,
      kind: kind,
      currencyCode: ref.read(financeCurrencyProvider),
      initialDate: defaultFinanceEntryDate(
        month: ref.read(financeMonthProvider),
        now: DateTime.now(),
      ),
    );
    if (entry != null) month.show(entry.occurredOn);
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    FinanceEntry entry,
  ) async {
    final month = ref.read(financeMonthProvider.notifier);
    final edited = await editFinanceEntry(context, ref, entry);
    // Операция, перенесённая в другой месяц, с экрана не пропадает: финансы
    // идут за ней.
    if (edited != null) month.show(edited.occurredOn);
  }
}
