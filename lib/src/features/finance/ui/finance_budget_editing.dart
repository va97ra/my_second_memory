import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/finance_budgets_controller.dart';
import 'widgets/finance_budget_sheet.dart';
import 'widgets/finance_entry_sheet_launcher.dart';

/// Адрес экрана лимита.
String financeBudgetLocation(String id) =>
    '/tools/finance/budget/${Uri.encodeComponent(id)}';

/// Заводит лимит в валюте [currencyCode] или правит [budget].
Future<void> editFinanceBudget(
  BuildContext context,
  WidgetRef ref, {
  required String currencyCode,
  FinanceBudget? budget,
}) async {
  final controller = ref.read(financeBudgetsControllerProvider.notifier);
  await showFinanceSheet<FinanceBudget>(
    context,
    FinanceBudgetSheet(
        currencyCode: currencyCode, budget: budget, onSave: controller.save),
  );
}

/// Спрашивает, удалить ли лимит.
Future<bool> confirmFinanceBudgetDelete(BuildContext context) async {
  final strings = AppStrings.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(strings.budgetDeleteQuestion),
          content: Text(strings.budgetDeleteNote),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(strings.cancel),
            ),
            FilledButton(
              key: const ValueKey('finance_budget_delete_confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(strings.delete),
            ),
          ],
        ),
      ) ??
      false;
}
