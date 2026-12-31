import 'package:flutter/material.dart';

/// Переход календаря к соседнему году: уходящая страница уезжает вверх или
/// вниз, приходящая — следом за ней.
///
/// Пока уходящей нет, показывается только приходящая — так календарь стоит
/// между переходами.
class CalendarYearSlide extends StatelessWidget {
  const CalendarYearSlide({
    super.key,
    required this.animation,
    required this.direction,
    required this.incoming,
    this.outgoing,
  });

  final Animation<double> animation;

  /// `1` — следующий год, `-1` — предыдущий.
  final int direction;

  final Widget incoming;
  final Widget? outgoing;

  @override
  Widget build(BuildContext context) {
    final outgoingPage = outgoing;
    if (outgoingPage == null) return ClipRect(child: incoming);

    return ClipRect(
      child: LayoutBuilder(
        builder: (context, constraints) => AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            final progress = Curves.easeOutCubic.transform(animation.value);
            final height = constraints.maxHeight;
            return Stack(
              fit: StackFit.expand,
              children: [
                Transform.translate(
                  key: const ValueKey('calendar_page_outgoing'),
                  offset: Offset(0, -direction * height * progress),
                  child: IgnorePointer(child: outgoingPage),
                ),
                Transform.translate(
                  key: const ValueKey('calendar_page_incoming'),
                  offset: Offset(0, direction * height * (1 - progress)),
                  child: incoming,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
