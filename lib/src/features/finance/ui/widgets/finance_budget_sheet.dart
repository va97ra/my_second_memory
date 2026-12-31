import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'finance_amount_field.dart';
import 'finance_sheet_form.dart';

/// Лимит: на что и сколько выделено.
class FinanceBudgetSheet extends StatefulWidget {
  const FinanceBudgetSheet({
    required this.currencyCode,
    required this.onSave,
    this.budget,
    super.key,
  });

  final Future<void> Function(FinanceBudget) onSave;
  final String currencyCode;

  /// Правимый лимит; `null` — новый.
  final FinanceBudget? budget;

  @override
  State<FinanceBudgetSheet> createState() => _FinanceBudgetSheetState();
}

class _FinanceBudgetSheetState extends State<FinanceBudgetSheet> {
  late final _createdAt = widget.budget?.createdAt ?? DateTime.now();
  late final _name = TextEditingController(text: widget.budget?.name ?? '');
  late final _amount = TextEditingController(text: widget.budget?.amount ?? '');

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return FinanceSheetForm(
      title: widget.budget == null ? strings.budgetAdd : strings.budgetEdit,
      onSave: _save,
      fields: [
        TextFormField(
          key: const ValueKey('finance_budget_name'),
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: strings.budgetName,
            hintText: strings.budgetNameHint,
          ),
          validator: (value) =>
              (value ?? '').trim().isEmpty ? strings.budgetNameRequired : null,
        ),
        FinanceAmountField(
          controller: _amount,
          currencyCode: widget.currencyCode,
          label: strings.budgetAmount,
        ),
      ],
    );
  }

  Future<void> _save() async {
    final now = DateTime.now();
    final old = widget.budget;
    final value = old?.copyWith(
          name: _name.text,
          amount: _amount.text,
          updatedAt: now,
        ) ??
        FinanceBudget(
          id: 'budget-${_createdAt.microsecondsSinceEpoch}',
          name: _name.text,
          amount: _amount.text,
          currencyCode: widget.currencyCode,
          createdAt: _createdAt,
          updatedAt: now,
        );
    await widget.onSave(value);
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context, value);
    }
  }
}
