import 'package:flutter/material.dart';

/// Число, которое досчитывает до своего значения: видно, что сумма выросла
/// или убыла, а не просто сменилась.
class CountUp extends StatelessWidget {
  const CountUp({
    required this.value,
    required this.exact,
    required this.format,
    this.style,
    super.key,
  });

  final double value;

  /// Чем кончается счёт: сумма до копейки.
  final String exact;

  /// Промежуточные числа, целые.
  final String Function(int value) format;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
        builder: (context, shown, _) => Text(
          shown == value ? exact : format(shown.round()),
          // Диктору нужен итог, а не счёт.
          semanticsLabel: exact,
          maxLines: 1,
          style: style?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );
}
