import 'package:flutter/material.dart';
import 'package:ez_design/ez_design.dart';

/// Квадратная кнопка действия рядом с полем записи.
class SquareActionButton extends StatelessWidget {
  const SquareActionButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onPressed,
    this.size = 42,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final face = Color.alphaBlend(
      color.withValues(alpha: 0.16),
      colors.surfaceContainerHighest,
    );
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon),
      style: IconButton.styleFrom(fixedSize: Size.square(size)).merge(
        keycapInColor(
          Theme.of(context).iconButtonTheme.style,
          face,
          ink: legibleOn(color, face, ratio: 3),
        ),
      ),
    );
  }
}
