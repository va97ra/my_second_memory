import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../navigation/page_navigation.dart';
import '../../../shared/ui/chrome/main_page_header.dart';
import '../state/finance_budget_selectors.dart';
import '../state/finance_budgets_controller.dart';
import '../state/finance_controller.dart';
import '../state/finance_month_ledger.dart';
import 'finance_budget_editing.dart';
import 'finance_entry_editing.dart';
import 'widgets/finance_budget_menu.dart';
import 'widgets/finance_loading.dart';
import 'widgets/finance_budget_overview.dart';
import 'widgets/finance_category_totals.dart';
import 'widgets/finance_ledger.dart';
import 'widgets/ledger_paper.dart';

/// Лимит: сколько осталось, на что потрачено и сами траты за всё время.
class FinanceBudgetScreen extends ConsumerWidget {
  const FinanceBudgetScreen({required this.budgetId, super.key});

  final String budgetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final budgetLoad = ref.watch(financeBudgetsLoadProvider);
    final entries = ref.watch(financeEntriesLoadProvider);
    final ready = budgetLoad.hasValue &&
        entries.hasValue &&
        !entries.hasError &&
        !budgetLoad.hasError;
    final progress = ref.watch(financeBudgetProgressProvider(budgetId));
    return WarmGradientBackground(
      child: Column(
        children: [
          PageColumn(
            child: MainPageHeader(
              title: progress?.budget.name ?? strings.budget,
              backLocation: '/tools/finance',
              actions: [
                if (ready && progress != null)
                  FinanceBudgetMenu(
                    onEdit: () => editFinanceBudget(
                      context,
                      ref,
                      currencyCode: progress.budget.currencyCode,
                      budget: progress.budget,
                    ),
                    onDelete: () => _delete(context, ref),
                  ),
              ],
            ),
          ),
          Expanded(
            child: switch (progress) {
              _ when budgetLoad.hasError || budgetLoad.isLoading =>
                const FinanceLoading(budgets: true),
              _ when entries.hasError || entries.isLoading =>
                const FinanceLoading(budgets: false),
              final progress? => _content(context, ref, progress),
              null => Center(child: Text(strings.budgetMissing)),
            },
          ),
        ],
      ),
    );
  }

  Widget _content(
    BuildContext context,
    WidgetRef ref,
    FinanceBudgetProgress progress,
  ) {
    final strings = AppStrings.of(context);
    return CustomScrollView(
      key: const ValueKey('finance_budget_scroll'),
      slivers: [
        SliverToBoxAdapter(
          child: PageColumn(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  FinanceBudgetOverview(progress: progress),
                  if (progress.categories.isNotEmpty)
                    LedgerPaper(
                      key: const ValueKey('finance_budget_categories'),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: FinanceCategoryTotals(
                          categories: progress.categories,
                          currencyCode: progress.budget.currencyCode,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        FinanceLedger(
          days: FinanceDayGroup.fromEntries(progress.entries),
          emptyText: strings.budgetNoEntries,
          split: false,
          onAdd: (kind) => addFinanceEntry(
            context,
            ref,
            kind: kind,
            currencyCode: progress.budget.currencyCode,
            initialDate: DateTime.now(),
            budgetId: budgetId,
          ),
          onEdit: (entry) => editFinanceEntry(context, ref, entry),
        ),
      ],
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(financeBudgetsControllerProvider.notifier);
    if (!await confirmFinanceBudgetDelete(context) || !context.mounted) return;
    PressFeedbackScope.of(context)?.press(PressFeel.discard);
    try {
      await controller.delete(budgetId);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.of(context).saveFailed)),
        );
      }
      return;
    }
    if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
      await context.closePage();
    }
  }
}
