import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../themes/notebook/daylight.dart';
import '../../tokens/app_textures.dart';
import '../../tokens/shader_asset.dart';

/// Выпуклое стекло поверх снимка страницы. Одно на весь проект: и большая
/// линза, и крошечная в годовом календаре рисуются здесь.
abstract final class LensGlass {
  /// Во сколько раз крупнее видна середина. К краю стекло скругляется и
  /// возвращает всё на место, поэтому за своё место оно не выходит.
  static const zoom = 1.2;

  /// Без шейдера день просто крупнее соседей.
  static final asset = ShaderAsset(AppTextures.lensGlass);

  /// Скругление стекла — доля его меньшей стороны.
  static const _roundness = 0.22;
  static const _maxRadius = 16.0;

  /// Тень стекла не выходит за его край дальше этого.
  static const _reach = 32.0;

  static double _radiusOf(Size size) =>
      (size.shortestSide * _roundness).clamp(0, _maxRadius).toDouble();

  /// Кладёт на [canvas] стекло [glass], а под ним [page] — снимок страницы,
  /// занимающий на ней [pageRect]; без него снято ровно место стекла.
  ///
  /// [focus] — место на стекле, вокруг которого страница крупнее. [gleam] —
  /// путь бегущего блика от 0 до 1, [presence] — насколько стекло уже легло.
  static void paint(
    Canvas canvas,
    Rect glass, {
    required ui.FragmentShader? shader,
    required ui.Image page,
    Rect? pageRect,
    required double density,
    required bool dark,
    required Alignment focus,
    double gleam = 1,
    double presence = 1,
  }) {
    if (presence < 1) {
      canvas.saveLayer(
        glass.inflate(_reach),
        Paint()..color = const Color(0xFF000000).withValues(alpha: presence),
      );
    }
    _paint(
      canvas,
      glass,
      page,
      pageRect ?? glass,
      shader: shader,
      density: density,
      dark: dark,
      focus: focus,
      gleam: gleam,
    );
    if (presence < 1) canvas.restore();
  }

  static void _paint(
    Canvas canvas,
    Rect glass,
    ui.Image page,
    Rect pageRect, {
    required ui.FragmentShader? shader,
    required double density,
    required bool dark,
    required Alignment focus,
    required double gleam,
  }) {
    final radius = _radiusOf(glass.size);
    final shape = RRect.fromRectAndRadius(glass, Radius.circular(radius));
    for (final shadow in _shadows(radius, dark: dark)) {
      canvas.drawRRect(
        shape.shift(shadow.offset).inflate(shadow.spreadRadius),
        shadow.toPaint(),
      );
    }

    // Место стекла на снимке, в долях его сторон.
    final spot = Rect.fromLTWH(
      (glass.left - pageRect.left) / pageRect.width,
      (glass.top - pageRect.top) / pageRect.height,
      glass.width / pageRect.width,
      glass.height / pageRect.height,
    );
    if (shader == null) {
      final place = Rect.fromLTWH(
        spot.left * page.width,
        spot.top * page.height,
        spot.width * page.width,
        spot.height * page.height,
      );
      canvas
        ..save()
        ..clipRRect(shape)
        ..drawImageRect(
          page,
          focus.inscribe(place.size / zoom, place),
          glass,
          Paint()..filterQuality = FilterQuality.medium,
        )
        ..restore();
      return;
    }
    shader
      ..setFloat(0, glass.width)
      ..setFloat(1, glass.height)
      ..setFloat(2, radius)
      ..setFloat(3, 1 / density)
      ..setFloat(4, Daylight.at(DateTime.now()).x * 2 - 1)
      ..setFloat(5, gleam)
      ..setFloat(6, dark ? 1 : 0)
      ..setFloat(7, zoom)
      ..setFloat(8, spot.left)
      ..setFloat(9, spot.top)
      ..setFloat(10, spot.width)
      ..setFloat(11, spot.height)
      ..setFloat(12, (focus.x + 1) / 2)
      ..setFloat(13, (focus.y + 1) / 2)
      ..setImageSampler(0, page, filterQuality: FilterQuality.medium);
    canvas
      ..save()
      ..translate(glass.left, glass.top)
      ..drawRect(Offset.zero & glass.size, Paint()..shader = shader)
      ..restore();
  }

  /// Тень от толщины стекла и холодный свет, который оно пропускает на страницу.
  static List<BoxShadow> _shadows(double radius, {required bool dark}) => [
        BoxShadow(
          color: const Color(0xFF0A1424).withValues(alpha: dark ? 0.7 : 0.42),
          offset: Offset(0, radius * 0.22),
          blurRadius: radius * 0.45,
        ),
        BoxShadow(
          color: const Color(0xFFBFE8FF).withValues(alpha: dark ? 0.45 : 0.8),
          blurRadius: radius * 0.3,
        ),
      ];
}
