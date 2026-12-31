import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/page_hint_row.dart';

/// Высота полосы выбора режима: её держит сама полоса, а не экран вокруг.
const double calculatorModeBarHeight = 44;

/// Полоса над калькулятором: подсказка страницы и выбор режима.
///
/// Подсказка стоит в этом же ряду, а не строкой над ним: шапки у калькулятора
/// нет, и отдельная строка отнималась бы у клавиатуры.
class CalculatorModeBar extends StatelessWidget {
  const CalculatorModeBar({
    required this.hint,
    required this.standardLabel,
    required this.scientificLabel,
    required this.scientific,
    required this.onModeChanged,
    super.key,
  });

  final String hint;
  final String standardLabel;
  final String scientificLabel;
  final bool scientific;
  final ValueChanged<bool> onModeChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: calculatorModeBarHeight,
      child: PageHintRow(hint: hint, child: _modes()),
    );
  }

  Widget _modes() => KeycapChoice<bool>(
        key: const ValueKey('calculator_mode'),
        height: calculatorModeBarHeight,
        options: {false: standardLabel, true: scientificLabel},
        selected: scientific,
        onSelected: onModeChanged,
      );
}
