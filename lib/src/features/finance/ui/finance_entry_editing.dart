import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/finance_budget_selectors.dart';
import '../state/finance_budgets_controller.dart';
import '../state/finance_controller.dart';
import 'widgets/finance_entry_sheet_launcher.dart';

/// Открывает операцию по идентификатору — например, найденную поиском.
///
/// Лист открывается в валюте самой операции; месяц и валюта, выбранные в
/// финансах, остаются прежними. Операции уже нет — об этом говорит строка внизу.
Future<void> openFinanceEntryById(
  BuildContext context,
  WidgetRef ref,
  String id,
) async {
  await ref.read(financeControllerProvider.notifier).load();
  if (!context.mounted) return;
  final entry = ref.read(financeEntryByIdProvider(id));
  if (entry == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.of(context).financeEntryMissing)),
    );
    return;
  }
  await editFinanceEntry(context, ref, entry);
}

/// Правит операцию [entry]; возвращает записанное или `null`, если лист
/// закрыли либо операцию в нём удалили.
Future<FinanceEntry?> editFinanceEntry(
  BuildContext context,
  WidgetRef ref,
  FinanceEntry entry,
) async {
  final controller = ref.read(financeControllerProvider.notifier);
  final budgets = await _budgets(ref, entry.currencyCode);
  if (!context.mounted) return null;
  return showFinanceEntrySheet(
    context,
    kind: entry.kind,
    onSave: controller.update,
    currencyCode: entry.currencyCode,
    categories: _categories(context, ref, entry.kind, entry.currencyCode),
    budgets: budgets,
    initialDate: entry.occurredOn,
    entry: entry,
    onDelete: () => _deleteEntry(context, ref, entry),
  );
}

/// Заводит операцию. [initialDate] — день, которым лист откроется, [budgetId] —
/// лимит, уже выбранный в нём.
Future<FinanceEntry?> addFinanceEntry(
  BuildContext context,
  WidgetRef ref, {
  required FinanceEntryKind kind,
  required String currencyCode,
  required DateTime initialDate,
  String? budgetId,
}) async {
  final controller = ref.read(financeControllerProvider.notifier);
  final budgets = await _budgets(ref, currencyCode);
  if (!context.mounted) return null;
  return showFinanceEntrySheet(
    context,
    kind: kind,
    onSave: controller.add,
    currencyCode: currencyCode,
    categories: _categories(context, ref, kind, currencyCode),
    budgets: budgets,
    initialDate: initialDate,
    budgetId: budgetId,
  );
}

/// Удаляет операцию, спросив подтверждение.
Future<bool> _deleteEntry(
  BuildContext context,
  WidgetRef ref,
  FinanceEntry entry,
) async {
  final strings = AppStrings.of(context);
  final controller = ref.read(financeControllerProvider.notifier);
  final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(strings.deleteOperationQuestion),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(strings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(strings.delete),
            ),
          ],
        ),
      ) ??
      false;
  if (!confirmed) return false;
  if (context.mounted) {
    PressFeedbackScope.of(context)?.press(PressFeel.discard);
  }
  await controller.delete(entry.id);
  return true;
}

/// Лимиты на выбор.
///
/// Лимиты лежат отдельно от операций, и нечитаемые лимиты операцию не
/// запирают: лист открывается без поля лимита, а привязка остаётся прежней.
Future<List<FinanceBudget>> _budgets(WidgetRef ref, String currencyCode) async {
  try {
    await ref.read(financeBudgetsControllerProvider.notifier).load();
  } catch (_) {
    return const [];
  }
  if (!ref.context.mounted) return const [];
  return ref.read(financeBudgetsOfCurrencyProvider(currencyCode));
}

/// Категории на выбор: обычные и уже вписанные человеком в этом журнале.
List<String> _categories(
  BuildContext context,
  WidgetRef ref,
  FinanceEntryKind kind,
  String currencyCode,
) {
  final strings = AppStrings.of(context);
  return {
    ...kind == FinanceEntryKind.income
        ? strings.defaultIncomeCategories
        : strings.defaultExpenseCategories,
    for (final entry in ref.read(financeControllerProvider))
      if (entry.kind == kind && entry.currencyCode == currencyCode)
        entry.category,
  }.toList();
}
