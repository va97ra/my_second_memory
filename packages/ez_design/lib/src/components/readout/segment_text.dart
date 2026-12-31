import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'lit_ink.dart';
import 'segment_digit.dart';

/// Число на светящемся табло: семь сегментов на разряд, пустые разряды чуть
/// видны. То, чего сегментами не написать, светится обычными буквами.
class SegmentText extends StatelessWidget {
  const SegmentText(this.text, {this.cells = 12, super.key});

  final String text;

  /// Сколько разрядов у табло. Длинное число добавляет свои и мельчает.
  final int cells;

  @override
  Widget build(BuildContext context) {
    final digits = SegmentDigit.read(text);
    return Semantics(
      label: text,
      child: ExcludeSemantics(
        child: digits == null
            ? Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text,
                    maxLines: 1,
                    textScaler: TextScaler.noScaling,
                    style: LitInk.text.copyWith(fontSize: 20),
                  ),
                ),
              )
            : CustomPaint(
                size: Size.infinite,
                painter: _SegmentPainter(digits, cells),
              ),
      ),
    );
  }
}

class _SegmentPainter extends CustomPainter {
  const _SegmentPainter(this.digits, this.cells);

  final List<SegmentDigit> digits;
  final int cells;

  @override
  void paint(Canvas canvas, Size size) {
    final count = math.max(cells, digits.length);
    final height =
        math.min(size.height, size.width / count / SegmentDigit.aspect);
    final step = height * SegmentDigit.aspect;
    final top = (size.height - height) / 2;
    final lit = Path();
    final dim = Path();
    for (var cell = 0; cell < count; cell++) {
      final at = Offset(size.width - step * (cell + 1), top);
      final digit =
          cell < digits.length ? digits[digits.length - 1 - cell] : null;
      SegmentDigit.empty.addTo(dim, at, height);
      digit?.addTo(lit, at, height);
    }
    canvas
      ..drawPath(dim, Paint()..color = LitInk.body.withValues(alpha: 0.075))
      ..drawPath(
        lit,
        Paint()
          ..color = LitInk.halo.withValues(alpha: 0.6)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, height * 0.16),
      )
      ..drawPath(
        lit,
        Paint()
          ..color = LitInk.halo
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, height * 0.035),
      )
      ..drawPath(
        lit,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [LitInk.body, LitInk.core, LitInk.body],
          ).createShader(Rect.fromLTWH(0, top, size.width, height)),
      );
  }

  @override
  bool shouldRepaint(_SegmentPainter old) =>
      old.digits != digits || old.cells != cells;
}
