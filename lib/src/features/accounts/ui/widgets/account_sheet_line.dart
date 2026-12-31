import 'dart:math' as math;

import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Разметка листа аккаунта: поля тетради слева и строки, на которых пишут.
abstract final class AccountSheet {
  /// Ширина полей: на них стоят значки.
  static const margin = 52.0;
  static const right = 6.0;
}

/// Черта полей во всю высоту листа, как в тетради.
class AccountSheetMargin extends CustomPainter {
  const AccountSheetMargin(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawLine(
        const Offset(AccountSheet.margin, 0),
        Offset(AccountSheet.margin, size.height),
        Paint()
          ..color = color.withValues(alpha: 0.45)
          ..strokeWidth = 1,
      );

  @override
  bool shouldRepaint(AccountSheetMargin old) => old.color != color;
}

/// Строка под полем. Когда в поле пишут, по ней слева направо проводят
/// чернилами: штрих неровный, как от руки.
class AccountSheetLine extends CustomPainter {
  const AccountSheetLine({required this.ink, required this.drawn});

  final Color ink;

  /// Сколько штриха проведено: от 0 до 1.
  final double drawn;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height - 1;
    canvas.drawLine(
      Offset(0, y),
      Offset(size.width, y),
      Paint()
        ..color = AppPalette.writingLine
        ..strokeWidth = 1,
    );
    if (drawn <= 0) return;
    const from = AccountSheet.margin + 6;
    final length = (size.width - from - AccountSheet.right) * drawn;
    final upper = <Offset>[];
    final lower = <Offset>[];
    const steps = 40;
    for (var i = 0; i <= steps; i++) {
      final x = length * i / steps;
      final wave = 0.7 * math.sin(x / 31) + 0.35 * math.sin(x / 11 + 1);
      // Перо ложится и отрывается: к концам штрих тоньше.
      final ends = math.min(1.0, math.min(x, length - x) / 14);
      final half = 0.4 + (0.75 + 0.2 * math.sin(x / 23)) * ends;
      upper.add(Offset(from + x, y + wave - half));
      lower.add(Offset(from + x, y + wave + half));
    }
    canvas.drawPath(
      Path()..addPolygon([...upper, ...lower.reversed], true),
      Paint()..color = ink,
    );
  }

  @override
  bool shouldRepaint(AccountSheetLine old) =>
      old.ink != ink || old.drawn != drawn;
}
