import 'dart:typed_data';
import 'dart:ui';

import 'sheet_pose.dart';

/// Тень летящего листка на стене: чем он дальше, тем она ниже и мягче.
///
/// Мягкий край — сетка, прозрачная снаружи, а не размытие: размывать лист в
/// полстраницы на каждом кадре видеочип не успевает, и полёт шёл рывками.
void paintSheetShadow(Canvas canvas, SheetPose pose, {double shown = 1}) {
  final soft = 8 + 26 * pose.lift;
  final drop = Offset(0, 3 + 24 * pose.lift);
  final dark = shown * (0.34 - 0.08 * pose.lift);

  const side = _rims * 2 + _inner + 1;
  final positions = Float32List(side * side * 2);
  final colors = Int32List(side * side);
  final cells = <int>[];
  for (var r = 0, i = 0; r < side; r++) {
    final (v, below) = _place(r);
    for (var c = 0; c < side; c++, i++) {
      final (u, beyond) = _place(c);
      final point = pose.at(u, v) +
          _away(pose.at(1, v) - pose.at(0, v)) * (beyond * soft) +
          _away(pose.at(u, 1) - pose.at(u, 0)) * (below * soft) +
          drop;
      positions[i * 2] = point.dx;
      positions[i * 2 + 1] = point.dy;
      final shade = dark * _fade(beyond) * _fade(below);
      colors[i] = (shade * 255).round() << 24;
      if (r == side - 1 || c == side - 1) continue;
      cells.addAll([i, i + 1, i + side, i + 1, i + side + 1, i + side]);
    }
  }
  final mesh = Vertices.raw(
    VertexMode.triangles,
    positions,
    colors: colors,
    indices: Uint16List.fromList(cells),
  );
  canvas.drawVertices(mesh, BlendMode.dst, Paint());
  mesh.dispose();
}

/// Колец мягкого края и делений самого листка.
const _rims = 4;
const _inner = 10;

/// Место линии сетки: на листке от 0 до 1 и насколько за краем, от -1 до 1.
(double, double) _place(int index) {
  final inside = index - _rims;
  if (inside < 0) return (0, inside / _rims);
  if (inside > _inner) return (1, (inside - _inner) / _rims);
  return (inside / _inner, 0);
}

double _fade(double beyond) {
  final left = 1 - beyond.abs();
  return left * left * (3 - 2 * left);
}

/// Куда от листка наружу. Лист ребром стороны не имеет: тень остаётся узкой.
Offset _away(Offset span) {
  final length = span.distance;
  return length < 1 ? Offset.zero : span / length;
}
