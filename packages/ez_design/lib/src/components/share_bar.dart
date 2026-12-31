import 'package:flutter/material.dart';

/// Полоса доли, от нуля до единицы: сколько куплено, потрачено, сделано.
/// Растёт с нуля и дальше меняется плавно.
class ShareBar extends StatelessWidget {
  const ShareBar({
    required this.share,
    required this.color,
    this.height = 8,
    super.key,
  });

  final double share;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final track =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.14);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: share),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => ExcludeSemantics(
        child: LinearProgressIndicator(
          value: value,
          minHeight: height,
          color: color,
          backgroundColor: track,
          borderRadius: BorderRadius.circular(height / 2),
        ),
      ),
    );
  }
}
