import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'finance_entry_sheet.dart';

Future<FinanceEntry?> showFinanceEntrySheet(
  BuildContext context, {
  required FinanceEntryKind kind,
  required Future<void> Function(FinanceEntry) onSave,
  required String currencyCode,
  required List<String> categories,
  required List<FinanceBudget> budgets,
  required DateTime initialDate,
  FinanceEntry? entry,
  Future<bool> Function()? onDelete,
  String? budgetId,
}) =>
    showFinanceSheet(
      context,
      FinanceEntrySheet(
        kind: kind,
        onSave: onSave,
        currencyCode: currencyCode,
        categories: categories,
        budgets: budgets,
        initialDate: initialDate,
        entry: entry,
        onDelete: onDelete,
        budgetId: budgetId,
      ),
    );

/// Лист формы в финансах: операция, лимит.
///
/// [sheet] собран один раз и отдаётся тем же самым: пока клавиатура выезжает,
/// Flutter пересобирает обёртку модального листа на каждом кадре, и с нею
/// пересобирались бы все поля внутри.
Future<T?> showFinanceSheet<T>(BuildContext context, Widget sheet) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 120),
        reverseDuration: Duration(milliseconds: 110),
      ),
      builder: (context) => sheet,
    );
