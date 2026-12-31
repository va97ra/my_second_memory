import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Полоса палитры с подписью. [step] — на сколько её сдвигают без пальца,
/// со специальных возможностей.
class ThemeColorTrack extends StatelessWidget {
  const ThemeColorTrack({
    required this.label,
    required this.value,
    required this.gradient,
    required this.thumbColor,
    required this.onChanged,
    required this.onChangeEnd,
    required this.step,
    super.key,
  });

  final String label;
  final double value;
  final LinearGradient gradient;
  final Color thumbColor;
  final ValueChanged<double> onChanged;
  final VoidCallback onChangeEnd;
  final double step;

  void _stepBy(double delta) {
    onChanged(value + delta);
    onChangeEnd();
  }

  @override
  Widget build(BuildContext context) => Row(
        children: [
          SizedBox(
            width: 96,
            child: ExcludeSemantics(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ),
          Expanded(
            child: ColorGradientTrack(
              semanticLabel: label,
              value: value,
              gradient: gradient,
              thumbColor: thumbColor,
              onChanged: onChanged,
              onChangeEnd: onChangeEnd,
              onDecrease: () => _stepBy(-step),
              onIncrease: () => _stepBy(step),
            ),
          ),
        ],
      );
}
