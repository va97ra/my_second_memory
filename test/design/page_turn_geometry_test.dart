import 'dart:math' as math;
import 'dart:ui';

import 'package:ez_design/src/components/page_turn/page_sheet_geometry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const size = Size(400, 800);

  test('лист не растягивается, пока загибается', () {
    final sheet = PageSheetGeometry(size, 0.5);
    const samples = 800;
    var length = 0.0;
    var last = (across: 0.0, height: 0.0);
    // Вдоль нормали сгиба: поперёк неё бумага остаётся прямой.
    final start = Offset(sheet.fold, size.height / 2);
    for (var i = 0; i <= samples; i++) {
      final bend = sheet.radius * math.pi * i / samples;
      final angle = sheet.angleOf(bend);
      final now = (
        across: sheet.radius * math.sin(angle),
        height: sheet.radius * (1 - math.cos(angle)),
      );
      if (i > 0) {
        length += math.sqrt(
          math.pow(now.across - last.across, 2) +
              math.pow(now.height - last.height, 2),
        );
      }
      last = now;
    }
    expect(length, closeTo(math.pi * sheet.radius, 0.1));
    expect(sheet.place(start.dx, start.dy).angle, 0);
  });

  test('в начале лист лежит, в конце весь ушёл за корешок', () {
    final flat = PageSheetGeometry(size, 0);
    final turned = PageSheetGeometry(size, 1);
    for (final corner in const [
      Offset.zero,
      Offset(400, 0),
      Offset(0, 800),
      Offset(400, 800),
    ]) {
      expect(flat.place(corner.dx, corner.dy).position, corner);
      expect(
        turned.place(corner.dx, corner.dy).position.dx,
        lessThanOrEqualTo(0.5),
        reason: '$corner',
      );
    }
  });

  test('берут лист за нижний угол, а под конец он загибается ровно', () {
    final moving = PageSheetGeometry(size, 0.4);
    expect(moving.bendOf(400, 800), greaterThan(moving.bendOf(400, 0)));
    expect(PageSheetGeometry(size, 1).normal.dy, closeTo(0, 0.001));
  });

  test('доля переворота находится по месту сгиба', () {
    expect(
      PageSheetGeometry.progressAt(size, PageSheetGeometry.startOf(size)),
      0,
    );
    var last = 0.0;
    for (var fold = 400.0; fold >= 0; fold -= 50) {
      final progress = PageSheetGeometry.progressAt(size, fold);
      expect(progress, greaterThan(last));
      last = progress;
    }
    expect(PageSheetGeometry.progressAt(size, -1000), 1);
  });
}
