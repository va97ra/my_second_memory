import 'package:flutter/material.dart';

import '../../tokens/shader_asset.dart';
import '../press_pulse.dart';
import 'keycap_surface.dart';

/// Клавиша: крышка в гнезде. Палец утапливает крышку, отпустил — она пружинит
/// обратно.
class Keycap extends StatelessWidget {
  const Keycap({
    required this.face,
    required this.child,
    this.pressed = false,
    this.enabled = true,
    this.radius = usualRadius,
    super.key,
  });

  static const usualRadius = 8.0;

  /// Ход крышки под пальцем.
  static const depth = KeycapSurface.depth;

  final Color face;
  final bool pressed;

  /// Погашенная клавиша уже лежит в гнезде: нажимать нечего.
  final bool enabled;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final down = pressed || !enabled;
    return ShaderBuilder(
      asset: KeycapSurface.shader,
      builder: (context, shader) => TweenAnimationBuilder<double>(
        tween: Tween(end: down ? 1 : 0),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : down
                ? const Duration(milliseconds: 50)
                : PressPulse.duration,
        curve: down ? Curves.easeOut : Curves.easeOutBack,
        child: child,
        builder: (context, travel, child) => CustomPaint(
          painter: KeycapSurface(
            instance: shader,
            face: face,
            travel: travel.clamp(0.0, 1.0),
            radius: radius,
            alive: enabled,
            density: MediaQuery.devicePixelRatioOf(context),
          ),
          child: Transform.translate(
            offset: Offset(0, (travel - 0.5) * depth),
            child: child,
          ),
        ),
      ),
    );
  }
}
