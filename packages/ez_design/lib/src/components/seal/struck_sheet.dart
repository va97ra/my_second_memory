import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Листок, по которому ударила печать: его прижало к стене, он чуть качнулся
/// на булавке и выровнялся.
class StruckSheet extends StatefulWidget {
  const StruckSheet({required this.child, super.key});

  final Widget child;

  @override
  State<StruckSheet> createState() => StruckSheetState();
}

class StruckSheetState extends State<StruckSheet>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 450);

  /// Насколько листок сжимается под печатью и насколько качается, радианы:
  /// движение видно, но текст на нём читается не отрываясь.
  static const _depth = 0.035;
  static const _swing = 0.026;

  /// Доля времени, пока печать ещё прижимает листок.
  static const _held = 0.17;

  late final AnimationController _blow;

  /// Печать ударила.
  void strike() => _blow.forward(from: 0);

  @override
  void initState() {
    super.initState();
    _blow = AnimationController(vsync: this, duration: _duration, value: 1);
  }

  @override
  void dispose() {
    _blow.dispose();
    super.dispose();
  }

  Matrix4 _pose(double t) {
    if (t >= 1) return Matrix4.identity();
    final pressed = t < _held
        ? Curves.easeOut.transform((t / 0.06).clamp(0, 1))
        : 1 - Curves.easeOutCubic.transform((t - _held) / (1 - _held));
    // Качание гаснет, и последний размах кончается ровно на месте.
    final sway = math.sin(t * math.pi * 5) * math.exp(-4.2 * t) * (1 - t);
    return Matrix4.identity()
      ..rotateZ(_swing * sway)
      ..scaleByDouble(1 - _depth * pressed, 1 - _depth * pressed, 1, 1);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _blow,
        child: widget.child,
        builder: (context, child) => Transform(
          transform: _pose(_blow.value),
          // Листок висит на булавке, она у верхнего края.
          alignment: const Alignment(0, -0.92),
          child: child,
        ),
      );
}
