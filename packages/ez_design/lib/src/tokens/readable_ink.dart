import 'package:flutter/material.dart';

/// Чернила, читаемые поверх [background].
///
/// Цвет человек выбирает сам — от почти белого до почти чёрного, — поэтому
/// «белым по цвету» не обойтись: на светлом фоне белое пропадает. Из белых и
/// чёрных берутся те, у которых с фоном больше контраст.
Color readableInkOn(Color background) {
  const light = Color(0xFFFFFFFF);
  const dark = Color(0xFF17140F);
  return contrastBetween(light, background) > contrastBetween(dark, background)
      ? light
      : dark;
}

/// Тот же цвет, но доведённый до читаемого текста на [ground]: темнее на
/// светлом, светлее на тёмном. Уже читаемый остаётся как есть.
Color legibleOn(Color color, Color ground, {double ratio = 4.5}) {
  final towardsDark = ground.computeLuminance() > 0.18;
  final hsl = HSLColor.fromColor(color);
  var lightness = hsl.lightness;
  var result = color;
  while (contrastBetween(result, ground) < ratio &&
      lightness > 0 &&
      lightness < 1) {
    lightness = (lightness + (towardsDark ? -0.02 : 0.02)).clamp(0.0, 1.0);
    result = hsl.withLightness(lightness).toColor();
  }
  return result;
}

/// Контраст двух цветов по WCAG: от 1 до 21.
double contrastBetween(Color first, Color second) {
  final a = first.computeLuminance();
  final b = second.computeLuminance();
  return a > b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
}
