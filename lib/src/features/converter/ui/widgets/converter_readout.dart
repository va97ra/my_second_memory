import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/device_key.dart';
import '../../../../shared/ui/keycap_picker_sheet.dart';
import '../../state/converter_controller.dart';

/// Табло забирает высоту, которая не нужна клавишам, но не больше этой.
const double converterReadoutHeight = 132;
const double converterReadoutMaxHeight = 190;

/// Табло в две строки и у каждой — клавиша её единицы. Набирают в ту строку,
/// у которой горит указатель; другую зажигает касание.
class ConverterReadout extends StatelessWidget {
  const ConverterReadout({
    required this.state,
    required this.onActivate,
    required this.onUnit,
    super.key,
  });

  final ConverterState state;
  final ValueChanged<ConverterSide> onActivate;
  final void Function(ConverterSide side, String unitId) onUnit;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: converterReadoutHeight,
          maxHeight: converterReadoutMaxHeight,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: deviceKeyGap,
          children: [
            Expanded(
              child: LitGlass(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      for (final side in ConverterSide.values)
                        Expanded(child: _line(context, side)),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 86,
              child: Column(
                spacing: deviceKeyGap,
                children: [
                  for (final side in ConverterSide.values)
                    Expanded(child: _unitKey(context, side)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _line(BuildContext context, ConverterSide side) {
    final active = side == state.entry;
    return Semantics(
      button: true,
      selected: active,
      child: NotebookPressable(
        onTap: () => onActivate(side),
        pulse: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 5, 10, 5),
          child: Row(
            children: [
              Icon(
                Icons.arrow_right_rounded,
                size: 22,
                color: LitInk.body.withValues(alpha: active ? 1 : 0.1),
                shadows: active ? LitInk.text.shadows : null,
              ),
              Expanded(
                child: SegmentText(
                  _shown(side),
                  key: ValueKey('converter_value_${side.name}'),
                  cells: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _shown(ConverterSide side) =>
      side == state.entry ? state.raw : state.reading(side)?.number ?? '';

  Widget _unitKey(BuildContext context, ConverterSide side) {
    final unit = state.units
        .where((item) => item.id == state.unitIdOf(side))
        .firstOrNull;
    return DeviceKey(
      key: ValueKey('converter_unit_${side.name}'),
      label: unit?.symbol ?? state.unitIdOf(side),
      onPressed: () => _pickUnit(context, side),
    );
  }

  Future<void> _pickUnit(BuildContext context, ConverterSide side) async {
    final strings = AppStrings.of(context);
    final picked = await showKeycapPicker(
      context,
      title: side == ConverterSide.left ? strings.from : strings.to,
      selected: state.unitIdOf(side),
      options: [
        for (final item in state.units) KeycapOption(item.id, item.symbol),
      ],
    );
    if (picked != null) onUnit(side, picked);
  }
}
