import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'hung_sheet.dart';

/// Полёт листка между стеной и открытой страницей: из чего он нарисован и по
/// каким часам идёт.
@immutable
class SheetFlight {
  const SheetFlight({
    required this.pin,
    required this.wall,
    required this.face,
    required this.shade,
    required this.desk,
    required this.card,
    required this.landing,
    required this.closing,
  });

  /// С этого места раскрытый листок почти лёг.
  static const _landed = 0.62;

  /// Куда в стену воткнута булавка.
  final Offset pin;

  /// Стена, с которой сняли листок. Булавка осталась в ней.
  final ui.Image wall;

  /// Сам листок и отдельно тень, которую он бросал на стену: у обоих вокруг
  /// одинаковые поля.
  final ui.Image face;
  final ui.Image shade;

  /// Снимок открытой страницы.
  final ui.Image desk;

  /// Место листка на стене.
  final SheetPlace card;

  /// Место листа на открытой странице. `null` — листком становится она вся.
  final Rect? landing;
  final bool closing;

  /// 0 — висит на стене, 1 — лежит раскрытый.
  double opennessAt(double progress) => closing ? 1 - progress : progress;

  /// Снимки принадлежат полёту и уходят вместе с ним.
  void dispose() {
    wall.dispose();
    face.dispose();
    shade.dispose();
    desk.dispose();
  }

  /// Дальше листок досматривают по желанию: нажатие сразу его укладывает.
  bool yields(double progress) => !closing && progress >= _landed;
}
