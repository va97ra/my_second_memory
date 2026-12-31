import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

/// Какими словами и цветом показывать остаток лимита.
extension FinanceBudgetLabels on FinanceBudgetProgress {
  /// «Осталось» или «Перерасход»: минус перед суммой читают не все.
  String remainingLabel(AppStrings strings) =>
      isOverspent ? strings.budgetOverspent : strings.budgetRemaining;

  String remainingMoney(AppStrings strings) =>
      strings.money(remaining.abs().toString(), budget.currencyCode);

  /// Зелёный, пока запас есть; жёлтый, когда его меньше пятой части; красный
  /// при перерасходе.
  Color get stateColor {
    if (isOverspent) return AppPalette.danger;
    return usedShare > 0.8 ? AppPalette.warning : AppPalette.success;
  }
}
