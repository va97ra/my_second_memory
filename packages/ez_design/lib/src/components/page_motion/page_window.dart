import 'package:flutter/material.dart';

/// Окно, в котором видна раскрывающаяся страница: от нажатой карточки до
/// всего экрана.
@immutable
class PageWindow {
  const PageWindow({
    required this.rect,
    required this.openness,
    required this.presence,
  });

  const PageWindow._full(this.rect)
      : openness = 1,
        presence = 1;

  factory PageWindow.full(Size size) => PageWindow._full(Offset.zero & size);

  /// [openness] — от карточки до страницы. Без [origin] страница не
  /// вырастает, а чуть приближается и проявляется.
  factory PageWindow.at({
    required Size size,
    required Rect? origin,
    required double openness,
  }) {
    final full = Offset.zero & size;
    final from = origin ??
        Rect.fromCenter(
          center: full.center,
          width: size.width * _unknown,
          height: size.height * _unknown,
        );
    return PageWindow(
      rect: Rect.lerp(from, full, openness)!,
      openness: openness,
      presence: Interval(0, origin == null ? 0.6 : 0.16).transform(openness),
    );
  }

  static const _unknown = 0.92;
  static const _radius = 8.0;

  final Rect rect;
  final double openness;

  /// Насколько видно само окно: у самой карточки оно растворяется в ней.
  final double presence;

  RRect get shape =>
      RRect.fromRectAndRadius(rect, Radius.circular(_radius * (1 - openness)));
}
