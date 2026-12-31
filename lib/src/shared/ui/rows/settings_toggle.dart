import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Рычажок в пазу: паз включённого горит. Только показывает: нажимается вся
/// строка.
class SettingsToggle extends StatelessWidget {
  const SettingsToggle({super.key, required this.value});

  static const _duration = Duration(milliseconds: 130);
  static const _size = Size(48, 26);
  static const _knob = 22.0;

  final bool value;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: value ? 1 : 0),
        duration:
            MediaQuery.disableAnimationsOf(context) ? Duration.zero : _duration,
        curve: Curves.easeOutCubic,
        builder: (context, at, knob) => CustomPaint(
          painter: _Slot(
            lamp: Theme.of(context).colorScheme.primary,
            glow: at,
          ),
          child: SizedBox.fromSize(
            size: _size,
            child: Align(alignment: Alignment(at * 2 - 1, 0), child: knob),
          ),
        ),
        child: const SizedBox(
          width: _knob + 4,
          height: _knob + 4,
          child: Keycap(
            face: AppPalette.paper,
            radius: _knob / 2,
            child: SizedBox.expand(),
          ),
        ),
      );
}

/// Паз, вырезанный в клавише: сверху тень от края, снизу край ловит свет.
class _Slot extends CustomPainter {
  const _Slot({required this.lamp, required this.glow});

  final Color lamp;

  /// Горит ли паз, от 0 до 1.
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final slot = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(1),
      Radius.circular(size.height / 2),
    );
    if (glow > 0) {
      canvas.drawRRect(
        slot,
        Paint()
          ..color = lamp.withValues(alpha: 0.55 * glow)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    canvas
      ..drawRRect(
        slot.shift(const Offset(0, 1)),
        Paint()..color = Colors.white.withValues(alpha: 0.28),
      )
      ..drawRRect(
        slot,
        Paint()..color = Color.lerp(const Color(0xFF3A3A42), lamp, glow)!,
      )
      ..drawRRect(
        slot,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.5),
              Colors.black.withValues(alpha: 0),
            ],
            stops: const [0, 0.6],
          ).createShader(slot.outerRect),
      );
  }

  @override
  bool shouldRepaint(_Slot old) => old.lamp != lamp || old.glow != glow;
}
