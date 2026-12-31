import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'sheet_pose.dart';

/// Выгнутый листок как сетка: натягивает на него картинку или цвет.
class SheetMesh {
  const SheetMesh({
    required this.canvas,
    required this.page,
    required this.pose,
    required this.density,
  });

  static const _columns = 32;
  static const _rows = 8;

  final Canvas canvas;
  final Size page;
  final SheetPose pose;

  /// Точек снимка на логический пиксель.
  final double density;

  /// Стороны листка от дальней к ближней: ближнюю рисуют последней. `true` —
  /// лицо.
  List<bool> get farToNear => _depthOf(front: true) <= _depthOf(front: false)
      ? const [true, false]
      : const [false, true];

  double _depthOf({required bool front}) {
    var sum = 0.0, count = 0;
    for (final v in const [0.0, 0.5, 1.0]) {
      for (var i = 0; i < _columns; i++) {
        if (pose.frontAt(i / _columns, (i + 1) / _columns, v) != front) {
          continue;
        }
        sum += pose.depthAt((i + 0.5) / _columns, v);
        count++;
      }
    }
    return count == 0 ? double.negativeInfinity : sum / count;
  }

  /// Кусок листка [part], залитый картинкой или цветом. Сторона, которая не
  /// видна, не рисуется.
  void draw({
    required bool front,
    ui.Image? image,
    Rect? from,
    Color? color,
    Rect part = const Rect.fromLTRB(0, 0, 1, 1),
  }) {
    const row = _columns + 1;
    const count = row * (_rows + 1);
    final positions = Float32List(count * 2);
    final texture = Float32List(count * 2);
    final colors = Int32List(count);
    final cells = <int>[];
    for (var r = 0, i = 0; r <= _rows; r++) {
      final down = r / _rows;
      final v = ui.lerpDouble(part.top, part.bottom, down)!;
      for (var c = 0; c <= _columns; c++, i++) {
        final u = ui.lerpDouble(part.left, part.right, c / _columns)!;
        final point = pose.at(u, v);
        positions[i * 2] = point.dx;
        positions[i * 2 + 1] = point.dy;
        if (from != null) {
          final x = front ? u : 1 - u;
          texture[i * 2] = (from.left + x * from.width) * density;
          texture[i * 2 + 1] = (from.top + down * from.height) * density;
        }
        final light = 0.55 + 0.45 * pose.lightAt(u, v);
        colors[i] = (color == null
                ? Color.from(alpha: 1, red: light, green: light, blue: light)
                : Color.from(
                    alpha: color.a,
                    red: color.r * light,
                    green: color.g * light,
                    blue: color.b * light,
                  ))
            .toARGB32();
        if (r == _rows || c == _columns) continue;
        final next = ui.lerpDouble(part.left, part.right, (c + 1) / _columns)!;
        if (pose.frontAt(u, next, v) != front) continue;
        cells.addAll([i, i + 1, i + row, i + 1, i + row + 1, i + row]);
      }
    }
    if (cells.isEmpty) return;
    final mesh = ui.Vertices.raw(
      VertexMode.triangles,
      positions,
      textureCoordinates: image == null ? null : texture,
      colors: colors,
      indices: Uint16List.fromList(cells),
    );
    if (image == null) {
      canvas.drawVertices(mesh, BlendMode.dst, Paint());
    } else {
      final shader = ui.ImageShader(
        image,
        TileMode.clamp,
        TileMode.clamp,
        Matrix4.identity().storage,
        filterQuality: FilterQuality.medium,
      );
      canvas.drawVertices(mesh, BlendMode.modulate, Paint()..shader = shader);
      shader.dispose();
    }
    mesh.dispose();
  }
}
