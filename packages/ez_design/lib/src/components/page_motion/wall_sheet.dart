import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Листок, приколотый к стене. Его страница не раскрывается окном: листок
/// снимают, переворачивают, и на обороте то, что в нём записано.
class WallSheet extends SingleChildRenderObjectWidget {
  const WallSheet({
    required this.id,
    required this.pin,
    required Widget super.child,
    super.key,
  });

  /// По нему листок находят на стене, когда его вешают обратно: за это время
  /// он мог переехать на другое место.
  final Object id;

  /// Куда воткнута булавка, считая от середины верхнего края листка. Она
  /// остаётся в стене, поэтому лежит рядом с листком, а не в нём.
  final Offset pin;

  @override
  RenderWallSheet createRenderObject(BuildContext context) =>
      RenderWallSheet(id: id, pin: pin);

  @override
  void updateRenderObject(BuildContext context, RenderWallSheet renderObject) =>
      renderObject
        ..id = id
        ..pin = pin;
}

/// Листок рисуется своим слоем: его можно снять отдельно от стены, а стену —
/// без него.
class RenderWallSheet extends RenderProxyBox {
  RenderWallSheet({required this.id, required this.pin});

  /// Тень листка выходит за его край не дальше этого.
  static const margin = 48.0;

  Object id;
  Offset pin;

  @override
  bool get isRepaintBoundary => true;

  @override
  OffsetLayer updateCompositedLayer({covariant OpacityLayer? oldLayer}) =>
      (oldLayer ?? OpacityLayer())..alpha = 255;

  @override
  bool hitTestSelf(Offset position) => true;

  /// Листок без тени или одна его тень — на месте всего листка.
  ui.Image picture(double density, {required bool shade}) => _without(
        [
          for (final part in _parts)
            if (part.isShade != shade) part.layer
        ],
        () => (layer! as OpacityLayer).toImageSync(
          (Offset.zero & size).inflate(margin),
          pixelRatio: density,
        ),
      );

  /// То, что [look] увидит на стене, если этого листка там нет.
  T awayFor<T>(T Function() look) => _without([layer], look);

  static T _without<T>(List<ContainerLayer?> hidden, T Function() look) {
    void show(int alpha) {
      for (final layer in hidden) {
        (layer! as OpacityLayer).alpha = alpha;
      }
    }

    show(0);
    try {
      return look();
    } finally {
      show(255);
    }
  }

  List<RenderWallSheetPart> get _parts {
    final parts = <RenderWallSheetPart>[];
    void visit(RenderObject node) {
      if (node is RenderWallSheetPart) {
        parts.add(node);
      } else {
        node.visitChildren(visit);
      }
    }

    visitChildren(visit);
    return parts;
  }
}

/// Бумага листка или его тень. Снятый листок улетает без тени: она остаётся на
/// стене и тает там.
class WallSheetPart extends SingleChildRenderObjectWidget {
  const WallSheetPart({
    required this.isShade,
    required Widget super.child,
    super.key,
  });

  final bool isShade;

  @override
  RenderWallSheetPart createRenderObject(BuildContext context) =>
      RenderWallSheetPart(isShade: isShade);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderWallSheetPart renderObject,
  ) =>
      renderObject.isShade = isShade;
}

/// Свой слой: одну часть снимают, спрятав другую.
class RenderWallSheetPart extends RenderProxyBox {
  RenderWallSheetPart({required this.isShade});

  bool isShade;

  @override
  bool get isRepaintBoundary => true;

  @override
  OffsetLayer updateCompositedLayer({covariant OpacityLayer? oldLayer}) =>
      (oldLayer ?? OpacityLayer())..alpha = 255;
}
