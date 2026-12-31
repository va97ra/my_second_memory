import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/device_key.dart';
import '../../../../shared/ui/device_key_grid.dart';
import '../../state/converter_controller.dart';

/// Клавиатура конвертера. Дюйм дробью набирают чертой и пробелом, градусы
/// бывают со знаком — эти клавиши меняются вместе с единицей.
class ConverterKeyboard extends StatelessWidget {
  const ConverterKeyboard({
    required this.state,
    required this.onKey,
    required this.onSwap,
    required this.onCopy,
    super.key,
  });

  final ConverterState state;
  final ValueChanged<String> onKey;
  final VoidCallback onSwap;

  /// `null` — копировать нечего.
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final unit =
        UnitConverter.unitOrNull(state.category, state.unitIdOf(state.entry));
    final fraction = unit?.display == UnitDisplay.inchFraction;
    Widget digit(String key) =>
        DeviceKey(label: key, onPressed: () => onKey(key));
    return DeviceKeyGrid(
      columns: 4,
      keys: [
        for (final key in const ['7', '8', '9']) digit(key),
        DeviceKey(
          label: strings.calculatorBackspace,
          icon: Icons.backspace_outlined,
          role: DeviceKeyRole.service,
          onPressed: () => onKey('backspace'),
        ),
        for (final key in const ['4', '5', '6']) digit(key),
        DeviceKey(
          label: 'C',
          role: DeviceKeyRole.clear,
          onPressed: () => onKey('C'),
        ),
        for (final key in const ['1', '2', '3']) digit(key),
        DeviceKey(
          label: strings.calculatorCopyResult,
          icon: Icons.copy_rounded,
          role: DeviceKeyRole.service,
          onPressed: onCopy,
        ),
        digit(
          fraction
              ? '/'
              : state.category == UnitCategory.temperature
                  ? '±'
                  : '00',
        ),
        digit('0'),
        if (fraction)
          DeviceKey(
            label: strings.converterSpace,
            icon: Icons.space_bar_rounded,
            onPressed: () => onKey(' '),
          )
        else
          DeviceKey(label: ',', onPressed: () => onKey('.')),
        DeviceKey(
          key: const ValueKey('converter_swap'),
          label: strings.swapCurrencies,
          icon: Icons.swap_vert_rounded,
          role: DeviceKeyRole.result,
          onPressed: onSwap,
        ),
      ],
    );
  }
}
