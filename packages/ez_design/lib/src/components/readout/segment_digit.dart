import 'dart:ui';

import 'package:flutter/foundation.dart';

/// Один разряд табло: какие из семи сегментов горят и стоит ли за ним точка.
@immutable
class SegmentDigit {
  const SegmentDigit(this.segments, {this.dot = false});

  /// Все семь: так видны погашенные разряды.
  static const empty = SegmentDigit('abcdefg');

  /// Ширина разряда вместе с просветом, доля высоты.
  static const aspect = 0.64;

  /// Горящие сегменты: `a` сверху и дальше по часовой, `g` посередине.
  final String segments;
  final bool dot;

  static const _signs = {
    '0': 'abcdef',
    '1': 'bc',
    '2': 'abged',
    '3': 'abgcd',
    '4': 'fgbc',
    '5': 'afgcd',
    '6': 'afgedc',
    '7': 'abc',
    '8': 'abcdefg',
    '9': 'abcdfg',
    '-': 'g',
    '−': 'g',
    'e': 'adefg',
    'E': 'adefg',
    ' ': '',
  };

  /// Разряды числа [text]. `null`, если сегментами его не написать.
  static List<SegmentDigit>? read(String text) {
    final digits = <SegmentDigit>[];
    for (final sign in text.split('')) {
      if (sign == '.' || sign == ',') {
        if (digits.isEmpty || digits.last.dot) return null;
        digits.last = SegmentDigit(digits.last.segments, dot: true);
      } else if (_signs[sign] case final segments?) {
        digits.add(SegmentDigit(segments));
      } else if (sign != '+') {
        return null;
      }
    }
    return digits;
  }

  void addTo(Path path, Offset at, double height) {
    // Знаки старых табло чуть наклонены вправо.
    final place = Float64List.fromList([
      height, 0, 0, 0, //
      -_slant * height, height, 0, 0, //
      0, 0, 1, 0, //
      at.dx + _slant * height, at.dy, 0, 1, //
    ]);
    for (final segment in segments.split('')) {
      path.addPath(_shapes[segment]!, Offset.zero, matrix4: place);
    }
    if (dot) path.addPath(_dot, Offset.zero, matrix4: place);
  }

  static const _slant = 0.09;
  static const _left = 0.06;
  static const _right = 0.46;
  static const _thick = 0.052;

  static final _dot = Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0.515, 0.885, 0.085, 0.085),
        const Radius.circular(0.03),
      ),
    );

  static final _shapes = {
    'a': _bar(const Offset(_left, 0.08), const Offset(_right, 0.08)),
    'b': _bar(const Offset(_right, 0.08), const Offset(_right, 0.5)),
    'c': _bar(const Offset(_right, 0.5), const Offset(_right, 0.92)),
    'd': _bar(const Offset(_left, 0.92), const Offset(_right, 0.92)),
    'e': _bar(const Offset(_left, 0.5), const Offset(_left, 0.92)),
    'f': _bar(const Offset(_left, 0.08), const Offset(_left, 0.5)),
    'g': _bar(const Offset(_left, 0.5), const Offset(_right, 0.5)),
  };

  /// Полоска со скошенными концами: соседние сегменты не слипаются.
  static Path _bar(Offset from, Offset to) {
    final along = (to - from) / (to - from).distance;
    final across = Offset(-along.dy, along.dx) * _thick;
    final start = from + along * 0.018;
    final end = to - along * 0.018;
    return Path()
      ..addPolygon(
        [
          start,
          start + along * _thick + across,
          end - along * _thick + across,
          end,
          end - along * _thick - across,
          start + along * _thick - across,
        ],
        true,
      );
  }

  @override
  bool operator ==(Object other) =>
      other is SegmentDigit && other.segments == segments && other.dot == dot;

  @override
  int get hashCode => Object.hash(segments, dot);
}
