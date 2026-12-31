import 'package:flutter/material.dart';

import '../../../../shared/ui/device_key.dart';
import '../../../../shared/ui/device_key_grid.dart';
import '../calculator_key_layouts.dart';

/// Клавиатура калькулятора по выбранной раскладке.
class CalculatorKeyboard extends StatelessWidget {
  const CalculatorKeyboard({
    required this.layout,
    required this.onKey,
    this.selectedKeys = const {},
    this.labels = const {},
    super.key,
  });

  final CalculatorKeyLayout layout;
  final ValueChanged<String> onKey;
  final Set<String> selectedKeys;
  final Map<String, String> labels;

  @override
  Widget build(BuildContext context) => DeviceKeyGrid(
        columns: layout.columns,
        keys: [for (final key in layout.keys) _key(key)],
      );

  Widget _key(String key) => DeviceKey(
        label: labels[key] ?? _label(key),
        icon: key == 'backspace' ? Icons.backspace_outlined : null,
        selected: selectedKeys.contains(key),
        role: calculatorKeyRole(key),
        onPressed: () => onKey(key),
      );

  /// Подписи собраны из знаков, которые есть в шрифте клавиатуры. Кубический
  /// корень как единый знак `∛` в нём отсутствует и приезжал из чужого шрифта,
  /// поэтому степень тройки ставится отдельным знаком перед корнем. Подпись
  /// клавиши стирания приходит переводом: у неё значок, а не знак.
  String _label(String value) => switch (value) {
        'sqrt' => '√',
        'cbrt' => '³√',
        'square' => 'x²',
        'cube' => 'x³',
        'power' => 'xʸ',
        'root' => 'ʸ√x',
        'reciprocal' => '1/x',
        'sign' => '±',
        'abs' => '|x|',
        'factorial' => 'n!',
        'angle' => 'DEG',
        'pi' => 'π',
        _ => value,
      };
}
