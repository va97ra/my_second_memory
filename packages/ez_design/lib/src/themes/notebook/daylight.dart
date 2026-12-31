import 'package:flutter/foundation.dart';

/// Где сейчас солнце над страницей и как ярко светит.
///
/// Утром свет падает слева, к вечеру уходит вправо, ночью остаётся слабым.
/// Идёт он непрерывно по часам, а не четырьмя картинками.
@immutable
class Daylight {
  const Daylight({required this.x, required this.strength});

  factory Daylight.at(DateTime time) {
    final hour = time.hour + time.minute / 60;
    final day = ((hour - _dawn) / (_dusk - _dawn)).clamp(0.0, 1.0);
    // Час на рассвет и час на закат: сила меняется плавно.
    final rise = (hour - _dawn + 1).clamp(0.0, 1.0);
    final set = (_dusk + 1 - hour).clamp(0.0, 1.0);
    return Daylight(
      x: 0.12 + 0.78 * day,
      strength: _night + (1 - _night) * rise * set,
    );
  }

  static const _dawn = 6.0;
  static const _dusk = 22.0;
  static const _night = 0.42;

  /// Доля ширины страницы.
  final double x;

  /// От ночной лампы до полного дня.
  final double strength;

  @override
  bool operator ==(Object other) =>
      other is Daylight && other.x == x && other.strength == strength;

  @override
  int get hashCode => Object.hash(x, strength);
}
