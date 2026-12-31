import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../tokens/shader_asset.dart';
import 'lens_glass.dart';
import 'lens_layer.dart';

/// Где лежит линза: над чем и какое место занимает само стекло.
typedef LensSpot = ({Object over, Rect glass});

/// Выпуклая линза, лежащая на [child]. Сменилась вещь под ней — стекло
/// переезжает по странице, и всё, над чем оно проходит, видно крупнее.
///
/// Блик пробегает по стеклу при появлении и в пути, а не по кругу: открытая
/// страница не тратит батарею.
class MagnifyingLens extends StatefulWidget {
  const MagnifyingLens({
    required this.spot,
    required this.child,
    this.focus = Alignment.center,
    this.onArrive,
    super.key,
  });

  /// `null` — линзы на странице нет.
  final LensSpot? spot;

  /// Место на стекле, вокруг которого страница крупнее.
  final Alignment focus;

  /// Линза доехала. Прерванный путь сюда не приходит.
  final ValueChanged<Object>? onArrive;
  final Widget child;

  @override
  State<MagnifyingLens> createState() => _MagnifyingLensState();
}

class _MagnifyingLensState extends State<MagnifyingLens>
    with SingleTickerProviderStateMixin {
  static const _gleamTime = Duration(milliseconds: 1000);

  /// Дальний путь дольше, но не вдвое: иначе через весь месяц линза летела бы.
  static const _shortWay = 260.0;
  static const _longWay = 380.0;
  static const _timePerPixel = 0.23;
  static const _ride = Cubic(0.4, 0, 0.12, 1);

  /// С такой высоты линзу кладут на страницу, где её не было.
  static const _lift = 14.0;

  late final AnimationController _progress = AnimationController(vsync: this)
    ..addStatusListener(_onStatus);

  Rect _from = Rect.zero;
  Rect _to = Rect.zero;
  double _presenceFrom = 0;
  double _presenceTo = 0;
  bool _riding = false;

  @override
  void initState() {
    super.initState();
    if (widget.spot case final spot?) {
      _from = _to = spot.glass;
      _presenceFrom = _presenceTo = 1;
      _progress
        ..duration = _gleamTime
        ..forward();
    }
  }

  @override
  void didUpdateWidget(MagnifyingLens oldWidget) {
    super.didUpdateWidget(oldWidget);
    final spot = widget.spot;
    if (spot?.over != oldWidget.spot?.over) {
      _rideFrom(_pose());
    } else if (spot != null && spot.glass != _to) {
      // Страницу перемерили: линза остаётся над той же вещью.
      if (!_riding) _from = spot.glass;
      _to = spot.glass;
    }
  }

  void _rideFrom(LensPose now) {
    final spot = widget.spot;
    _to = spot?.glass ?? now.glass;
    _from = now.presence == 0 ? _to.inflate(_lift) : now.glass;
    _presenceFrom = now.presence;
    _presenceTo = spot == null ? 0 : 1;
    _riding = true;
    final way = (_to.center - _from.center).distance;
    _progress.duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(
            milliseconds:
                (_shortWay + way * _timePerPixel).clamp(0, _longWay).round(),
          );
    _progress.forward(from: 0);
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !_riding) return;
    _riding = false;
    _from = _to;
    _presenceFrom = _presenceTo;
    final over = widget.spot?.over;
    if (over == null) return;
    // Без анимации путь кончается прямо посреди сборки страницы.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.spot?.over == over) widget.onArrive?.call(over);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  LensPose _pose() {
    final t = _riding ? _ride.transform(_progress.value) : 1.0;
    return (
      glass: Rect.lerp(_from, _to, t)!,
      way: _riding ? _from.expandToInclude(_to) : _to,
      presence: ui.lerpDouble(_presenceFrom, _presenceTo, t)!,
      gleam: _progress.value,
    );
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ShaderBuilder(
        asset: LensGlass.asset,
        builder: (context, shader) => LensLayer(
          pose: _pose,
          progress: _progress,
          look: (
            density: MediaQuery.devicePixelRatioOf(context),
            dark: Theme.of(context).brightness == Brightness.dark,
            focus: widget.focus,
            place: _to,
            shader: shader,
          ),
          child: widget.child,
        ),
      );
}
