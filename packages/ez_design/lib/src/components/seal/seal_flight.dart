import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../tokens/app_textures.dart';

/// Что случилось с печатью: ударила по листку и ушла совсем.
enum SealMoment { strike, gone }

/// Печать, которая прилетает к листку, бьёт по нему и уходит обратно.
///
/// Лежит в слое поверх страницы. Печать — снимок сцены `tool/textures/seal.py`,
/// и летит она по той же перспективе, из которой снята: поднятая к глазу, растёт
/// и отходит от него, а тень на бумаге расходится с ней в другую сторону.
class SealFlight extends StatefulWidget {
  const SealFlight({
    required this.target,
    required this.onMoment,
    super.key,
  });

  /// Где на листке останется оттиск. Листок могут сдвинуть прокруткой, поэтому
  /// место спрашивают на каждом кадре.
  final GlobalKey target;
  final ValueChanged<SealMoment> onMoment;

  @override
  State<SealFlight> createState() => _SealFlightState();
}

class _SealFlightState extends State<SealFlight>
    with SingleTickerProviderStateMixin {
  /// Вся сцена: в конце печати уже нет, а листок ещё стоит на месте, чтобы
  /// оттиск успели увидеть.
  static const _total = Duration(milliseconds: 900);
  static const _strike = 250 / 900;
  static const _lift = 340 / 900;
  static const _away = 660 / 900;

  /// Размеры сцены в точках листка: диаметр подошвы, сторона снимка, где на нём
  /// середина подошвы и откуда на неё смотрят.
  static const _sole = 74.0;
  static const _frame = 160.0;
  static const _middle = Offset(58, 86);
  static const _eye = Offset(-150, 185);
  static const _eyeHeight = 430.0;

  /// С какой высоты печать падает.
  static const _drop = 235.0;

  /// Насколько тень уходит от вещи, поднятой на единицу: окно слева сверху.
  static const _light = Offset(0.55, 0.95);

  late final AnimationController _scene =
      AnimationController(vsync: this, duration: _total)
        ..addListener(_tell)
        ..forward();
  final _told = <SealMoment>{};
  Rect? _place;

  @override
  void dispose() {
    _scene.dispose();
    super.dispose();
  }

  void _tell() {
    for (final (moment, at) in const [
      (SealMoment.strike, _strike),
      (SealMoment.gone, 1.0),
    ]) {
      if (_scene.value >= at && _told.add(moment)) widget.onMoment(moment);
    }
  }

  /// Высота над бумагой, от 0 до 1: печать разгоняется вниз, замирает на листке
  /// и уходит.
  double get _height {
    final t = _scene.value;
    if (t < _strike) return 1 - Curves.easeInQuad.transform(t / _strike);
    if (t < _lift) return 0;
    return Curves.easeInOutSine
        .transform(((t - _lift) / (_away - _lift)).clamp(0, 1));
  }

  /// Насколько печать видна: появляется в начале падения и тает на отлёте.
  double get _presence {
    final t = _scene.value;
    if (t < _strike) return (t / _strike / 0.35).clamp(0, 1);
    return 1 - ((t - _lift) / (_away - _lift) / 0.5 - 0.9).clamp(0, 1);
  }

  /// Прижатая печать чуть уходит в бумагу.
  double get _give {
    final t = (_scene.value - _strike) / (_lift - _strike);
    return t <= 0 || t >= 1 ? 0 : math.sin(math.pi * t);
  }

  /// Место оттиска в координатах слоя, где лежит печать.
  Rect? _find() {
    final box = widget.target.currentContext?.findRenderObject();
    final layer = Overlay.of(context).context.findRenderObject();
    if (box is RenderBox && box.attached && box.hasSize && layer != null) {
      _place = MatrixUtils.transformRect(
        box.getTransformTo(layer),
        Offset.zero & box.size,
      );
    }
    return _place;
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ExcludeSemantics(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _scene,
              builder: (context, _) {
                final place = _find();
                if (place == null || _scene.value >= _away) {
                  return const SizedBox.expand();
                }
                return Stack(fit: StackFit.expand, children: _seal(place));
              },
            ),
          ),
        ),
      );

  List<Widget> _seal(Rect place) {
    final unit = place.shortestSide / _sole;
    final height = _height * _drop;
    final near = _eyeHeight / (_eyeHeight - height);
    final presence = _presence;
    return [
      _shot(
        AppTextures.sealShadow,
        place.center + _light * height * unit,
        unit,
        // Чем выше вещь, тем бледнее от неё тень.
        presence * math.pow(1 - _height, 1.6).toDouble(),
      ),
      _shot(
        AppTextures.seal,
        place.center - _eye * unit * (near - 1),
        unit,
        presence,
        scale: near * (1 - 0.018 * _give),
        turn: 0.2 * _height,
      ),
    ];
  }

  Widget _shot(
    String asset,
    Offset at,
    double unit,
    double opacity, {
    double scale = 1,
    double turn = 0,
  }) {
    final origin = Alignment(
      _middle.dx * 2 / _frame - 1,
      _middle.dy * 2 / _frame - 1,
    );
    return Positioned(
      left: at.dx - _middle.dx * unit,
      top: at.dy - _middle.dy * unit,
      width: _frame * unit,
      height: _frame * unit,
      child: Transform.rotate(
        angle: turn,
        alignment: origin,
        child: Transform.scale(
          scale: scale,
          alignment: origin,
          child: Image.asset(
            asset,
            fit: BoxFit.fill,
            opacity: AlwaysStoppedAnimation(opacity),
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
    );
  }
}
