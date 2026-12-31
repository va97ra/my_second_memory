import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'page_sheet_geometry.dart';
import 'page_sheet_mesh.dart';

/// Рисует переворачиваемый лист: тень на странице под ним, лицо, тень
/// загнутой части на лице и изнанку.
class PageTurnPainter extends CustomPainter {
  PageTurnPainter({
    required this.progress,
    required this.front,
    required this.back,
    required this.shadow,
  }) : super(repaint: progress);

  /// 0 — лист лежит, 1 — перевёрнут.
  final Animation<double> progress;
  final ui.Image front;
  final ui.Image back;
  final Color shadow;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final sheet = PageSheetGeometry(size, progress.value);
    final ratio = front.width / size.width;
    final mesh = PageSheetMesh(sheet, ratio);
    // Приподнятый лист отрывается от страницы не сразу, а плавно.
    final lift = (math.sin(math.pi * progress.value) * 1.6).clamp(0.0, 1.0);

    _castShadow(canvas, size, sheet, lift);
    _drawSide(canvas, mesh.front, front);
    canvas.drawVertices(mesh.gloss, BlendMode.dst, Paint());
    canvas.drawPath(
      _turnedOutline(sheet),
      Paint()
        ..color = shadow.withValues(alpha: shadow.a * lift)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, sheet.radius * 0.32),
    );
    _drawSide(canvas, mesh.back, back);
    mesh.dispose();
  }

  void _drawSide(Canvas canvas, ui.Vertices side, ui.Image image) {
    final shader = ui.ImageShader(
      image,
      TileMode.clamp,
      TileMode.clamp,
      Matrix4.identity().storage,
      filterQuality: FilterQuality.medium,
    );
    canvas.drawVertices(side, BlendMode.modulate, Paint()..shader = shader);
    shader.dispose();
  }

  /// Тень от гребня на странице, которая открывается.
  void _castShadow(
    Canvas canvas,
    Size size,
    PageSheetGeometry sheet,
    double lift,
  ) {
    final crest = Offset(sheet.fold, size.height / 2) +
        sheet.normal * (sheet.radius * 0.7);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          crest,
          crest + sheet.normal * (sheet.radius * 2.6),
          [
            shadow.withValues(alpha: shadow.a * lift),
            shadow.withValues(alpha: shadow.a * lift * 0.28),
            shadow.withValues(alpha: 0),
          ],
          const [0, 0.42, 1],
        ),
    );
  }

  /// Очертание части, которая уже повёрнута изнанкой вверх.
  Path _turnedOutline(PageSheetGeometry sheet) {
    final Size(:width, :height) = sheet.size;
    double crestAt(double y) => (sheet.fold +
            (sheet.crest - (y - height / 2) * sheet.normal.dy) /
                sheet.normal.dx)
        .clamp(0.0, width);
    const steps = 12;
    final outline = <Offset>[
      for (var i = 0; i <= steps; i++)
        Offset(ui.lerpDouble(crestAt(0), width, i / steps)!, 0),
      for (var i = steps; i >= 0; i--)
        Offset(ui.lerpDouble(crestAt(height), width, i / steps)!, height),
    ];
    return Path()
      ..addPolygon(
        [for (final p in outline) sheet.place(p.dx, p.dy).position],
        true,
      );
  }

  @override
  bool shouldRepaint(PageTurnPainter old) =>
      old.progress != progress || old.front != front || old.back != back;
}
