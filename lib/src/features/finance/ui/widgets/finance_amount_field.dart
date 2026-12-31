import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Поле суммы: принимает только положительное число.
class FinanceAmountField extends StatelessWidget {
  const FinanceAmountField({
    required this.controller,
    required this.currencyCode,
    this.label,
    super.key,
  });

  final TextEditingController controller;
  final String currencyCode;

  /// Подпись поля; без неё — «Сумма».
  final String? label;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return TextFormField(
      key: const ValueKey('finance_amount'),
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[\d,.]')),
      ],
      decoration: InputDecoration(
        labelText: label ?? strings.amount,
        suffixText: currencyMark(currencyCode),
      ),
      validator: (value) => tryNormalizedMoneyAmount(value ?? '') == null
          ? strings.financeAmountRequired
          : null,
    );
  }
}
