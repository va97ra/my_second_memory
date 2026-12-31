import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'page_snapshot.dart';
import 'wall_sheet.dart';

/// Помечает лист, которым оборачивается снятый со стены листок. Без него
/// оборотом становится вся страница.
class SheetLanding extends StatelessWidget {
  const SheetLanding({required this.child, super.key});

  final Widget child;

  static SheetPlace? on(GlobalKey page) {
    final box = page.currentContext?.findRenderObject();
    if (box is! RenderBox) return null;
    final found = _topmost<RenderMetaData>(
      box,
      (node) => node.metaData is _LandingTag,
    );
    return found == null ? null : _placeOf(found, box);
  }

  @override
  Widget build(BuildContext context) =>
      MetaData(metaData: const _LandingTag(), child: child);
}

/// Свой тип, а не `Object()`: одинаковые константы — один и тот же объект, и
/// чужая метка сошла бы за эту.
class _LandingTag {
  const _LandingTag();
}

/// Место на странице: целиком и та часть, что не уехала за край прокрутки.
typedef SheetPlace = ({Rect whole, Rect seen});

/// Листок на стене: его место, булавка, бумага, её тень и стена без него.
typedef HungSheet = ({
  SheetPlace place,
  Offset pin,
  ui.Image face,
  ui.Image shade,
  ui.Image wall
});

/// Снимает листок [id] на странице [page]. `null` — его там нет или он почти
/// весь за краем.
HungSheet? hungSheetOn(GlobalKey page, Object id) {
  final context = page.currentContext;
  final box = context?.findRenderObject();
  if (context == null || box is! RenderBox) return null;
  final sheet = _topmost<RenderWallSheet>(box, (node) => node.id == id);
  final place = sheet == null ? null : _placeOf(sheet, box);
  if (sheet == null ||
      place == null ||
      place.seen.height <= place.whole.height / 2) {
    return null;
  }
  final wall = sheet.awayFor(() => snapshotOf(page));
  if (wall == null) return null;
  final density = MediaQuery.devicePixelRatioOf(context);
  return (
    place: place,
    pin: place.whole.topCenter + sheet.pin,
    face: sheet.picture(density, shade: false),
    shade: sheet.picture(density, shade: true),
    wall: wall,
  );
}

/// Самая верхняя подходящая вещь на [page], только из видимого.
T? _topmost<T extends RenderBox>(RenderBox page, bool Function(T node) test) {
  T? found;
  void visit(RenderObject node) {
    if (node is T && node.hasSize && test(node)) found = node;
    node.visitChildrenForSemantics(visit);
  }

  visit(page);
  return found;
}

SheetPlace? _placeOf(RenderBox box, RenderBox page) {
  final whole = _rectOn(page, box);
  final viewport = RenderAbstractViewport.maybeOf(box);
  final seen = whole.intersect(
    viewport is RenderBox
        ? _rectOn(page, viewport as RenderBox)
        : Offset.zero & page.size,
  );
  return seen.isEmpty ? null : (whole: whole, seen: seen);
}

Rect _rectOn(RenderBox page, RenderBox box) => MatrixUtils.transformRect(
      box.getTransformTo(page),
      Offset.zero & box.size,
    );
