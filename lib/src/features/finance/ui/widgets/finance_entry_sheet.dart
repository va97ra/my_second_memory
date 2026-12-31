import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'finance_amount_field.dart';
import 'finance_budget_field.dart';
import 'finance_category_field.dart';
import 'finance_date_field.dart';
import 'finance_sheet_form.dart';

class FinanceEntrySheet extends StatefulWidget {
  const FinanceEntrySheet({
    required this.kind,
    required this.onSave,
    required this.currencyCode,
    required this.categories,
    required this.budgets,
    required this.initialDate,
    this.entry,
    this.onDelete,
    this.budgetId,
    super.key,
  });

  final Future<void> Function(FinanceEntry) onSave;
  final FinanceEntryKind kind;
  final String currencyCode;
  final List<String> categories;

  /// Лимиты этой валюты. Пока их нет, поля лимита в листе нет.
  final List<FinanceBudget> budgets;
  final DateTime initialDate;

  /// Правимая операция; `null` — новая.
  final FinanceEntry? entry;

  /// Удаляет её, спросив; `false` — передумали, и лист остаётся открытым.
  final Future<bool> Function()? onDelete;

  /// Лимит новой операции.
  final String? budgetId;

  @override
  State<FinanceEntrySheet> createState() => _FinanceEntrySheetState();
}

class _FinanceEntrySheetState extends State<FinanceEntrySheet> {
  late final _createdAt = widget.entry?.createdAt ?? DateTime.now();
  late final _amount = TextEditingController(text: widget.entry?.amount ?? '');
  late final _description =
      TextEditingController(text: widget.entry?.description ?? '');
  late String _category = widget.entry?.category ?? '';
  late DateTime _date = widget.initialDate;

  /// Лимита с таким id может не быть на этом устройстве: он ещё не приехал с
  /// другого. Поле показывает «Без лимита», но привязку операция не теряет,
  /// пока человек не выберет сам.
  late String? _budgetId = widget.entry?.budgetId ?? widget.budgetId;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return FinanceSheetForm(
      title: _title(strings),
      onSave: _save,
      onDelete: widget.onDelete == null ? null : _delete,
      fields: [
        FinanceAmountField(
          controller: _amount,
          currencyCode: widget.currencyCode,
        ),
        FinanceCategoryField(
          initialValue: _category,
          categories: widget.categories,
          onChanged: (value) => _category = value,
        ),
        FinanceDateField(date: _date, onPressed: _pickDate),
        if (widget.budgets.isNotEmpty)
          FinanceBudgetField(
            budgets: widget.budgets,
            selectedId: widget.budgets.any((item) => item.id == _budgetId)
                ? _budgetId
                : null,
            onChanged: (id) => _budgetId = id,
          ),
        TextFormField(
          key: const ValueKey('finance_description'),
          controller: _description,
          maxLines: 2,
          decoration: InputDecoration(
            labelText: strings.financeDescription,
            hintText: strings.financeDescriptionHint,
          ),
        ),
      ],
    );
  }

  String _title(AppStrings strings) {
    if (widget.entry != null) return strings.editOperation;
    return widget.kind == FinanceEntryKind.income
        ? strings.addIncome
        : strings.addExpense;
  }

  Future<void> _pickDate() async {
    final value = await showDatePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
      initialDate: _date,
    );
    if (mounted && value != null) setState(() => _date = value);
  }

  Future<void> _delete() async {
    final deleted = await widget.onDelete!();
    if (deleted && mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context);
    }
  }

  Future<void> _save() async {
    final now = DateTime.now();
    final old = widget.entry;
    final value = FinanceEntry(
      id: old?.id ?? 'finance-${_createdAt.microsecondsSinceEpoch}',
      kind: widget.kind,
      amount: _amount.text,
      currencyCode: widget.currencyCode,
      category: _category.trim(),
      description: _description.text.trim(),
      occurredOn: DateTime(_date.year, _date.month, _date.day),
      createdAt: _createdAt,
      updatedAt: now,
      budgetId: _budgetId,
    );
    await widget.onSave(value);
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context, value);
    }
  }
}
