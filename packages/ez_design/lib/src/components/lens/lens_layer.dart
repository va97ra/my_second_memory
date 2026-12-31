import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'lens_glass.dart';

/// Где стекло сейчас, насколько оно уже легло и где бегущий по нему блик.
/// [way] — всё место, по которому оно едет; у лежащей линзы это само стекло.
typedef LensPose = ({Rect glass, Rect way, double presence, double gleam});

/// Как линза лежит на странице, пока она стоит.
typedef LensLook = ({
  double density,
  bool dark,
  Alignment focus,
  Rect place,
  ui.FragmentShader? shader,
});

class LensLayer extends SingleChildRenderObjectWidget {
  const LensLayer({
    required this.pose,
    required this.progress,
    required this.look,
    required Widget super.child,
    super.key,
  });

  final LensPose Function() pose;
  final Animation<double> progress;
  final LensLook look;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderLens(pose, progress, look);

  @override
  void updateRenderObject(BuildContext context, RenderLens renderObject) =>
      renderObject.look = look;
}

/// Рисует страницу своим слоем, снимает с него то, что под стеклом, и кладёт
/// стекло сверху. Сама страница остаётся живой: нажатия и подписи идут ей.
///
/// На весь путь линзы хватает одного снимка: заново страницу снимают, только
/// когда она перерисовалась или линза поехала в другое место.
class RenderLens extends RenderProxyBox {
  RenderLens(this._pose, this._progress, this._look);

  final LensPose Function() _pose;
  final Animation<double> _progress;

  LensLook _look;
  set look(LensLook value) {
    if (value == _look) return;
    _look = value;
    markNeedsPaint();
  }

  final LayerHandle<OffsetLayer> _page = LayerHandle<OffsetLayer>();
  ui.Image? _under;
  Rect _seen = Rect.zero;
  bool _stale = true;

  @override
  bool get isRepaintBoundary => true;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _progress.addListener(_slide);
  }

  @override
  void detach() {
    _progress.removeListener(_slide);
    super.detach();
  }

  /// Зовёт и сама страница, когда меняется: снимок больше не годится.
  @override
  void markNeedsPaint() {
    _stale = true;
    super.markNeedsPaint();
  }

  void _slide() => super.markNeedsPaint();

  @override
  void dispose() {
    _under?.dispose();
    _page.layer = null;
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final pose = _pose();
    if (pose.presence == 0) {
      _under?.dispose();
      _under = null;
      super.paint(context, offset);
      return;
    }
    final page = (_page.layer ??= OffsetLayer())..offset = offset;
    context.pushLayer(page, super.paint, Offset.zero);

    var under = _under;
    if (under == null || _stale || _seen != pose.way) {
      under?.dispose();
      // Плотность с запасом на увеличение, иначе число под стеклом мутное.
      under = _under = page.toImageSync(
        pose.way,
        pixelRatio: _look.density * LensGlass.zoom,
      );
      _seen = pose.way;
      _stale = false;
    }
    LensGlass.paint(
      context.canvas,
      pose.glass.shift(offset),
      shader: _look.shader,
      page: under,
      pageRect: pose.way.shift(offset),
      density: _look.density,
      dark: _look.dark,
      focus: _look.focus,
      gleam: pose.gleam,
      presence: pose.presence,
    );
  }
}
