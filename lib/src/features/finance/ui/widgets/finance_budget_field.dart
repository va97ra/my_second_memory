import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/keycap_picker_sheet.dart';
import '../../../../shared/ui/keycap_select.dart';

/// В счёт какого лимита идёт операция.
class FinanceBudgetField extends StatelessWidget {
  const FinanceBudgetField({
    required this.budgets,
    required this.selectedId,
    required this.onChanged,
    super.key,
  });

  final List<FinanceBudget> budgets;

  /// `null` — ни в какой.
  final String? selectedId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return KeycapSelect<String?>(
      key: const ValueKey('finance_budget'),
      label: strings.budget,
      selected: selectedId,
      options: [
        KeycapOption(null, strings.budgetNone),
        for (final budget in budgets) KeycapOption(budget.id, budget.name),
      ],
      onSelected: onChanged,
    );
  }
}
