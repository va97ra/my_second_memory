import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';

/// Где листок в этот миг полёта и как он выгнут.
///
/// Листок поворачивается вокруг своей вертикали, но ведёт себя как бумага, а
/// не как дощечка: края держит воздух, и они отстают от середины; низ
/// отстаёт от верха, и листок скручивается; по нему бежит волна.
class SheetPose {
  factory SheetPose({
    required Size page,
    required Rect card,
    required Rect landing,
    required double openness,
  }) {
    final path = Curves.easeInOutCubic.transform(openness);
    // Пока видно лицо, листок держит форму карточки: иначе её буквы вытянет.
    final reshape = const Interval(0.46, 0.96, curve: Curves.easeInOutCubic)
        .transform(openness);
    final width = ui.lerpDouble(card.width, landing.width, path)!;
    final aspect = ui.lerpDouble(
      card.height / card.width,
      landing.height / landing.width,
      reshape,
    )!;
    final lift = math.sin(math.pi * openness);
    // Летит к середине страницы и поворачивается в ту же сторону.
    final side = card.center.dx <= page.width / 2 ? 1.0 : -1.0;

    const row = _steps + 1;
    final across = Float64List(row * (_rows + 1));
    final towards = Float64List(across.length);
    final angles = Float64List(across.length);
    for (var r = 0; r <= _rows; r++) {
      final first = r * row;
      final turn = _turn.transform(
        ((openness - _twist * lift * (r / _rows - 0.5))).clamp(0.0, 1.0),
      );
      final drag = _drag * math.sin(math.pi * turn);
      for (var i = 0; i <= _steps; i++) {
        final u = i / _steps;
        final fromMiddle = 2 * u - 1;
        final wave = _wave *
            lift *
            math.sin(2 * math.pi * (1.1 * u + 0.35 * r / _rows - 2 * openness));
        final at = first + i;
        angles[at] = math.pi * turn - drag * fromMiddle * fromMiddle + wave;
        if (i == 0) continue;
        final angle = (angles[at] + angles[at - 1]) / 2;
        across[at] = across[at - 1] + math.cos(angle) / _steps;
        towards[at] = towards[at - 1] + side * math.sin(angle) / _steps;
      }
      final midX = across[first + _steps ~/ 2];
      final midZ = towards[first + _steps ~/ 2];
      for (var at = first; at < first + row; at++) {
        across[at] -= midX;
        towards[at] -= midZ;
      }
    }
    return SheetPose._(
      center: Offset.lerp(card.center, landing.center, path)! +
          Offset(
            // Бумага не летит по прямой: её сносит то в одну, то в другую.
            side * _sway * math.sin(2 * math.pi * openness) * lift,
            -_rise * lift,
          ),
      size: Size(width, width * aspect),
      lift: lift,
      tilt: side * _tilt * lift * math.cos(math.pi * openness * 0.8),
      eye: page.width * _eye,
      across: across,
      towards: towards,
      angles: angles,
    );
  }

  const SheetPose._({
    required this.center,
    required this.size,
    required this.lift,
    required this.tilt,
    required this.eye,
    required this.across,
    required this.towards,
    required this.angles,
  });

  static const _steps = 32;
  static const _rows = 8;
  static const _turn = Interval(0.08, 0.88, curve: Curves.easeInOutSine);

  /// Насколько края отстают от середины, радианы, и низ от верха, в долях
  /// полёта.
  static const _drag = 0.8;
  static const _twist = 0.028;

  /// Волна на бумаге, радианы.
  static const _wave = 0.2;
  static const _rise = 22.0;
  static const _sway = 12.0;
  static const _tilt = 0.09;

  /// Откуда смотрят, в ширинах страницы, и какую долю этого пути листок
  /// пролетает навстречу.
  static const _eye = 2.6;
  static const _approach = 0.075;

  /// Откуда падает свет, радианы от взгляда: на изгибе бумага темнеет.
  static const _light = 0.45;

  final Offset center;
  final Size size;

  /// 0 — лежит на стене или на странице, 1 — дальше всего от неё.
  final double lift;
  final double tilt;
  final double eye;
  final Float64List across;
  final Float64List towards;
  final Float64List angles;

  double _read(Float64List values, double u, double v) {
    final x = (u * _steps).clamp(0.0, _steps.toDouble());
    final y = (v * _rows).clamp(0.0, _rows.toDouble());
    final i = math.min(x.floor(), _steps - 1);
    final r = math.min(y.floor(), _rows - 1);
    final at = r * (_steps + 1) + i;
    final under = at + _steps + 1;
    final top = values[at] + (values[at + 1] - values[at]) * (x - i);
    final low = values[under] + (values[under + 1] - values[under]) * (x - i);
    return top + (low - top) * (y - r);
  }

  double depthAt(double u, double v) => _read(towards, u, v);

  /// 1 — освещён, как лежащий на странице, 0 — в тени изгиба.
  double lightAt(double u, double v) =>
      (math.cos(_read(angles, u, v) - _light).abs() / math.cos(_light))
          .clamp(0.0, 1.0);

  /// Точка листка на экране: [u] поперёк, [v] вниз, обе от 0 до 1.
  Offset at(double u, double v) {
    final near = _read(towards, u, v) * size.width + eye * _approach * lift;
    final zoom = eye / (eye - near);
    final x = _read(across, u, v) * size.width * zoom;
    final y = (v - 0.5) * size.height * zoom;
    final cos = math.cos(tilt);
    final sin = math.sin(tilt);
    return center + Offset(x * cos - y * sin, x * sin + y * cos);
  }

  /// Кусочек листка между [u] и [next] на высоте [v] виден с лица.
  bool frontAt(double u, double next, double v) => at(next, v).dx > at(u, v).dx;
}
