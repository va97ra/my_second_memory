import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../themes/paper_sheet.dart';
import '../wall_pin.dart';
import 'sheet_flight.dart';
import 'sheet_mesh.dart';
import 'sheet_pose.dart';
import 'sheet_shadow.dart';
import 'wall_sheet.dart';

/// Рисует полёт листка: стену без него, открытую страницу без листа, тень и сам
/// листок — лицо карточки, а после переворота оборот.
class SheetFlightPainter extends CustomPainter {
  SheetFlightPainter({
    required this.progress,
    required this.flight,
    required this.ground,
    required this.paper,
  }) : super(repaint: progress);

  final Animation<double> progress;
  final SheetFlight flight;

  /// Кожа под страницей: ею становится оборот, если листа на странице нет.
  final ui.Image? ground;
  final Color paper;

  /// За это время тень с места листка сходит на нет.
  static const _leaving = Interval(0, 0.2, curve: Curves.easeInOut);

  @override
  void paint(Canvas canvas, Size size) {
    final openness = flight.opennessAt(progress.value);
    final page = Offset.zero & size;
    final landing = flight.landing ?? page;
    final wallShown = 1 - const Interval(0.08, 0.62).transform(openness);

    // Стена без листка, но с булавкой: она никуда не улетает.
    _drawPage(canvas, page, flight.wall, wallShown);
    if (flight.landing != null) {
      _drawPage(
        canvas,
        page,
        flight.desk,
        const Interval(0.55, 0.95).transform(openness),
        clip: _around(page, landing),
      );
    }

    _drawSheet(canvas, size, landing, openness);

    // Пока листок на стене, булавка сидит поверх него.
    _drawPage(
      canvas,
      page,
      flight.wall,
      1 - const Interval(0, 0.1).transform(openness),
      clip: Path()
        ..addRect(Rect.fromCircle(center: flight.pin, radius: WallPin.size / 2)),
    );
  }

  void _drawPage(
    Canvas canvas,
    Rect page,
    ui.Image image,
    double shown, {
    Path? clip,
  }) {
    if (shown <= 0) return;
    canvas.save();
    if (clip != null) canvas.clipPath(clip);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      page,
      Paint()..color = Colors.black.withValues(alpha: shown),
    );
    canvas.restore();
  }

  /// Страница, кроме места листа.
  static Path _around(Rect page, Rect hole) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(page)
    ..addRRect(paperRadius.toRRect(hole));

  void _drawSheet(Canvas canvas, Size size, Rect landing, double openness) {
    final pose = SheetPose(
      page: size,
      card: flight.card.seen,
      landing: landing,
      openness: openness,
    );
    // Висел листок — тень у него со снимка, в воздухе — от изгиба. Одна тает,
    // пока набирает силу другая.
    final hung = 1 - _leaving.transform(openness);
    _drawShade(canvas, hung);
    if (hung < 1) paintSheetShadow(canvas, pose, shown: 1 - hung);
    final mesh = SheetMesh(
      canvas: canvas,
      page: size,
      pose: pose,
      density: flight.wall.width / size.width,
    );
    for (final front in mesh.farToNear) {
      if (!front) {
        _drawBack(mesh, landing, openness);
        continue;
      }
      final (:whole, :seen) = flight.card;
      mesh.draw(
        front: true,
        image: flight.face,
        from: seen.shift(-_faceOf(whole).topLeft),
      );
    }
  }

  void _drawShade(Canvas canvas, double shown) {
    final (:whole, :seen) = flight.card;
    final face = _faceOf(whole);
    // Что ушло за край прокрутки, там и остаётся.
    final clip = Rect.fromLTRB(
      seen.left > whole.left ? seen.left : face.left,
      seen.top > whole.top ? seen.top : face.top,
      seen.right < whole.right ? seen.right : face.right,
      seen.bottom < whole.bottom ? seen.bottom : face.bottom,
    );
    _drawPage(canvas, face, flight.shade, shown, clip: Path()..addRect(clip));
  }

  static Rect _faceOf(Rect sheet) => sheet.inflate(RenderWallSheet.margin);

  void _drawBack(SheetMesh mesh, Rect landing, double openness) {
    if (flight.landing == null && ground != null) {
      mesh.draw(front: false, image: ground, from: Offset.zero & mesh.page);
      final leather = const Interval(0.6, 1).transform(openness);
      mesh.draw(front: false, color: paper.withValues(alpha: 1 - leather));
    }
    // Страница на обороте одной ширины с листком. Что не помещается ниже,
    // откроется, когда он дорастёт; чего не хватает — чистая бумага.
    final sheet = mesh.pose.size;
    final height = landing.width * sheet.height / sheet.width;
    final shown = math.min(height, landing.height);
    if (shown < height - 0.5) mesh.draw(front: false, color: paper);
    mesh.draw(
      front: false,
      image: flight.desk,
      from: Rect.fromLTWH(landing.left, landing.top, landing.width, shown),
      part: Rect.fromLTRB(0, 0, 1, shown / height),
    );
  }

  @override
  bool shouldRepaint(SheetFlightPainter old) =>
      old.flight != flight || old.ground != ground || old.paper != paper;
}
