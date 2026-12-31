import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'calendar_year_geometry.dart';

/// Страница календаря и переход между месяцем и годом: месяц сворачивается в
/// свою клетку годовой сетки, а сетка подъезжает к ней из-за краёв, — и
/// обратно.
///
/// [zoom] — от 0 (месяц на всю страницу) до 1 (год). Обе страницы движутся
/// одним движением камеры: клетка [month] всё время лежит там, где сейчас
/// страница месяца, поэтому одна переходит в другую без скачка.
///
/// Двигаются снимки страниц, а не сами страницы: в году больше трёхсот дней, и
/// рисовать их заново на каждом кадре телефон не успевает. Страница, которая
/// была на экране, при этом не собирается заново — ни в начале, ни в конце.
class CalendarZoomTransition extends StatefulWidget {
  const CalendarZoomTransition({
    super.key,
    required this.zoom,
    required this.month,
    required this.monthPage,
    required this.yearPage,
  });

  final Animation<double> zoom;

  /// Номер месяца от 1 до 12 — клетка, в которую сворачивается страница.
  /// `null` — перехода нет, и на экране стоит одна страница.
  final int? month;
  final Widget? monthPage;
  final Widget? yearPage;

  @override
  State<CalendarZoomTransition> createState() => _CalendarZoomTransitionState();
}

class _CalendarZoomTransitionState extends State<CalendarZoomTransition> {
  late final _shots = SnapshotController(allowSnapshotting: _moving);

  /// Глазу страница ещё не видна, но уже рисуется: её снимок готов до того,
  /// как пальцы сдвинулись.
  static const _faintest = 1 / 255;

  bool get _moving => widget.month != null;

  @override
  void didUpdateWidget(CalendarZoomTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    _shots.allowSnapshotting = _moving;
  }

  @override
  void dispose() {
    _shots.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRect(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final geometry = CalendarYearGeometry(constraints.biggest);
            return IgnorePointer(
              ignoring: _moving,
              child: AnimatedBuilder(
                animation: widget.zoom,
                builder: (context, _) => _pages(geometry),
              ),
            );
          },
        ),
      );

  Widget _pages(CalendarYearGeometry geometry) {
    final page = geometry.page;
    final month = widget.month;
    final cell = month == null ? page : geometry.monthRect(month);
    final value = widget.zoom.value.clamp(0.0, 1.0);
    final frame = Rect.lerp(page, cell, value)!;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.yearPage case final year?)
          _page('year', year, _moving ? value : 1, cell, frame),
        if (widget.monthPage case final month?)
          _page('month', month, _moving ? 1 - value : 1, page, frame),
      ],
    );
  }

  Widget _page(String name, Widget page, double shown, Rect from, Rect to) =>
      Opacity(
        key: ValueKey('calendar_zoom_$name'),
        opacity: math.max(shown, _faintest),
        child: Transform(
          transform: CalendarYearGeometry.fit(from, to),
          child: SnapshotWidget(
            mode: SnapshotMode.permissive,
            autoresize: true,
            controller: _shots,
            child: page,
          ),
        ),
      );
}
