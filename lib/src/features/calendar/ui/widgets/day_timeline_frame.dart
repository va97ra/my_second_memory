import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'day_timeline_geometry.dart';
import 'day_timeline_handle.dart';
import 'day_timeline_range_label.dart';

/// Место рамки на шкале: и новой, и записи. Содержимое лежит посередине, а сверху
/// и снизу оставлено поле под флажки.
///
/// Поле обязательно: Flutter не отдаёт касания за границу виджета, и всё, что
/// просто нарисовано снаружи, пальцем не поймать.
class DayTimelineFrame extends StatelessWidget {
  const DayTimelineFrame({
    super.key,
    required this.start,
    required this.end,
    required this.showFlags,
    required this.showRange,
    required this.onDragStartEdge,
    required this.onDragEndEdge,
    required this.onRelease,
    this.onCancel,
    required this.child,
    this.indent = 0,
  });

  final int start;
  final int end;
  final double indent;
  final bool showFlags;

  /// Показывать ли время подписью над рамкой.
  final bool showRange;
  final void Function(int anchor, double travelled) onDragStartEdge;
  final void Function(int anchor, double travelled) onDragEndEdge;
  final VoidCallback onRelease;
  final VoidCallback? onCancel;
  final Widget child;

  static const _flagInset = 14.0;
  static const _rangeHeight = 22.0;

  /// Время пишут над рамкой. Когда её верх уехал за экран, подпись остаётся у
  /// края: пока тянут низ, время должно быть перед глазами.
  double _rangeTop(
    BuildContext context, {
    required double frame,
    required double above,
  }) {
    final position = Scrollable.of(context).position;
    final edge = position.hasPixels ? position.pixels - frame + 4 : 0.0;
    final lowest = above + dayTimelineOffsetOf(end - start) - _rangeHeight;
    return math.max(
      math.max(0, above - _rangeHeight - 2),
      math.min(edge, lowest),
    );
  }

  @override
  Widget build(BuildContext context) {
    final top = dayTimelineOffsetOf(start);
    final bottom = dayTimelineOffsetOf(end);
    final above = math.min(DayTimelineHandle.reach, top);
    final below = math.min(
      DayTimelineHandle.reach,
      24 * dayTimelineHourHeight - bottom,
    );

    return Positioned(
      top: top - above,
      left: dayTimelineGutterWidth + indent,
      right: 8,
      height: bottom - top + above + below,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
              top: above, bottom: below, left: 0, right: 0, child: child),
          if (showRange)
            ListenableBuilder(
              listenable: Scrollable.of(context).position,
              builder: (context, label) => Positioned(
                top: _rangeTop(context, frame: top - above, above: above),
                left: 4,
                child: label!,
              ),
              child: IgnorePointer(
                child: DayTimelineRangeLabel(
                  text: formatDayTimelineRange(start, end),
                ),
              ),
            ),
          // При первом движении над рамкой появляется подпись времени.
          // Флажки сохраняют свои жесты независимо от её позиции в Stack.
          if (showFlags) ...[
            Positioned(
              key: const ValueKey('timeline_start'),
              top: 0,
              right: _flagInset,
              child: DayTimelineHandle(
                isTop: true,
                outside: above,
                minutes: start,
                onDrag: onDragStartEdge,
                onRelease: onRelease,
                onCancel: onCancel,
              ),
            ),
            Positioned(
              key: const ValueKey('timeline_end'),
              bottom: 0,
              right: _flagInset,
              child: DayTimelineHandle(
                isTop: false,
                outside: below,
                minutes: end,
                onDrag: onDragEndEdge,
                onRelease: onRelease,
                onCancel: onCancel,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
