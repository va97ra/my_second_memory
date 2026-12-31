import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'lens_layer.dart';

/// Часть страницы под линзой со своим слоем. Перерисовалась она — линза
/// снимает её заново; обычный `RepaintBoundary` перемену от линзы скрыл бы.
class LensTile extends SingleChildRenderObjectWidget {
  const LensTile({required Widget super.child, super.key});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderLensTile();
}

class _RenderLensTile extends RenderRepaintBoundary {
  @override
  void markNeedsPaint() {
    super.markNeedsPaint();
    for (var node = parent; node != null; node = node.parent) {
      if (node is RenderLens) return node.markNeedsPaint();
    }
  }
}
