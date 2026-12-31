import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Кольцо «сделано из всего» с подписью внутри. Заполняется с нуля и дальше
/// доворачивается плавно.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    required this.share,
    required this.color,
    required this.label,
    this.size = 58,
    super.key,
  });

  final double share;
  final Color color;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: share),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => CustomPaint(
        size: Size.square(size),
        painter: _RingPainter(
          share: value,
          color: color,
          track: theme.colorScheme.onSurface.withValues(alpha: 0.14),
        ),
        child: child,
      ),
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: FittedBox(
            child: Text(
              label,
              textScaler: TextScaler.noScaling,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.share,
    required this.color,
    required this.track,
  });

  static const _width = 6.0;

  final double share;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final circle = (Offset.zero & size).deflate(_width / 2);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _width
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(circle, stroke..color = track);
    if (share <= 0) return;
    canvas.drawArc(
      circle,
      -math.pi / 2,
      math.pi * 2 * share,
      false,
      stroke..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.share != share || old.color != color || old.track != track;
}
