import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'page_sheet_geometry.dart';

/// Лист, нарезанный на клетки: лицо и изнанка отдельными наборами
/// треугольников.
///
/// Изнанка всегда выше лица, поэтому сортировать клетки не нужно: сначала
/// рисуется всё лицо, потом вся изнанка.
class PageSheetMesh {
  factory PageSheetMesh(PageSheetGeometry sheet, double ratio) {
    final size = sheet.size;
    const row = _columns + 1;
    const count = row * (_rows + 1);
    final positions = Float32List(count * 2);
    final texture = Float32List(count * 2);
    final frontLight = Int32List(count);
    final backLight = Int32List(count);
    final gloss = Int32List(count);
    final bends = Float64List(count);

    for (var r = 0, i = 0; r <= _rows; r++) {
      final y = size.height * r / _rows;
      for (var c = 0; c <= _columns; c++, i++) {
        final x = size.width * c / _columns;
        final (:position, :angle) = sheet.place(x, y);
        positions[i * 2] = position.dx;
        positions[i * 2 + 1] = position.dy;
        texture[i * 2] = x * ratio;
        texture[i * 2 + 1] = y * ratio;
        bends[i] = sheet.bendOf(x, y);
        frontLight[i] = _gray(1 - 0.5 * math.pow(math.sin(angle), 3));
        backLight[i] =
            _gray(0.42 + 0.58 * math.pow(-math.min(0, math.cos(angle)), 0.7));
        // Блик там, где лист повёрнут к лампе: сразу за сгибом.
        final shine = angle < math.pi / 2 ? math.sin(2 * angle) : 0.0;
        gloss[i] = ((shine * 34).round() << 24) | 0xFFFFFF;
      }
    }

    final front = <int>[];
    final back = <int>[];
    final cell = size.width / _columns;
    for (var r = 0; r < _rows; r++) {
      for (var c = 0; c < _columns; c++) {
        final a = r * row + c;
        final quad = [a, a + 1, a + row, a + 1, a + row + 1, a + row];
        // Клетка на самом гребне идёт в оба набора, иначе по нему видна щель.
        if (bends[a] < sheet.crest + cell) front.addAll(quad);
        if (bends[a + row + 1] > sheet.crest - cell) back.addAll(quad);
      }
    }

    ui.Vertices build(List<int> cells, Int32List? colors, {bool map = true}) =>
        ui.Vertices.raw(
          VertexMode.triangles,
          positions,
          textureCoordinates: map ? texture : null,
          colors: colors,
          indices: Uint16List.fromList(cells),
        );
    return PageSheetMesh._(
      front: build(front, frontLight),
      back: build(back, backLight),
      gloss: build(front, gloss, map: false),
    );
  }

  const PageSheetMesh._({
    required this.front,
    required this.back,
    required this.gloss,
  });

  static const _columns = 72;
  static const _rows = 24;

  final ui.Vertices front;
  final ui.Vertices back;
  final ui.Vertices gloss;

  void dispose() {
    front.dispose();
    back.dispose();
    gloss.dispose();
  }

  static int _gray(num light) {
    final value = (light * 255).round().clamp(0, 255);
    return 0xFF000000 | value << 16 | value << 8 | value;
  }
}
