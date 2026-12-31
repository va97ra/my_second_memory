import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

/// Сколько места занимает табло.
const double calculatorDisplayHeight = 112;

/// Табло: сверху набирают выражение, под ним светится ответ.
class CalculatorDisplay extends StatelessWidget {
  const CalculatorDisplay({
    required this.controller,
    required this.evaluation,
    required this.onChanged,
    required this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final CalculatorEvaluation evaluation;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) => SizedBox(
        key: const ValueKey('calculator_display'),
        height: calculatorDisplayHeight,
        child: LitGlass(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 2, 10, 8),
            child: Column(
              children: [
                SizedBox(height: 40, child: _expression()),
                Expanded(
                  child: SegmentText(
                    _result(AppStrings.of(context)),
                    key: const ValueKey('calculator_result'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _expression() => TextField(
        key: const ValueKey('calculator_expression'),
        controller: controller,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        maxLines: 1,
        textAlign: TextAlign.right,
        textAlignVertical: TextAlignVertical.center,
        style: LitInk.text.copyWith(fontSize: 17),
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        decoration: const InputDecoration.collapsed(hintText: ''),
      );

  String _result(AppStrings strings) {
    if (evaluation.value case final value?) {
      return calculatorDisplayValue(value);
    }
    if (evaluation.error case final error?) {
      return strings.calculatorError(error.name);
    }
    // Включённый калькулятор показывает ноль, недописанное выражение — ничего.
    return controller.text.isEmpty ? '0' : '';
  }
}

String calculatorDisplayValue(String value) {
  return value.startsWith('-') ? '−${value.substring(1)}' : value;
}
