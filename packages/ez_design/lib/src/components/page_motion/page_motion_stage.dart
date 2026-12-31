import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../themes/paper_sheet.dart';
import 'page_motion.dart';
import 'page_window.dart';
import 'page_window_view.dart';
import 'sheet_flight.dart';
import 'sheet_flight_painter.dart';

/// Рисует смену страниц: живую новую и снимок старой.
///
/// Дерево вокруг живой страницы одно и то же и в покое, и в движении: меняются
/// только числа, поэтому страница не теряет прокрутку и набранный текст.
class PageMotionStage extends StatelessWidget {
  const PageMotionStage({
    required this.motion,
    required this.progress,
    required this.leaving,
    required this.ground,
    required this.window,
    required this.flight,
    required this.covered,
    required this.child,
    super.key,
  });

  /// `null` — страница стоит.
  final PageMotion? motion;
  final Animation<double> progress;
  final ui.Image? leaving;
  final ui.Image? ground;
  final Rect? window;

  /// Листок в полёте. Обе страницы в нём нарисованы снимками, живая ждёт.
  final SheetFlight? flight;

  /// Живая страница рисуется, чтобы с неё сняли картинку, а видна старая.
  final bool covered;
  final Widget child;

  /// Насколько уезжает страница раздела, доля ширины.
  static const _shift = 0.24;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => ClipRect(
          child: AnimatedBuilder(
            animation: progress,
            child: child,
            builder: (context, page) => _stage(context, box.biggest, page!),
          ),
        ),
      );

  Widget _stage(BuildContext context, Size size, Widget page) {
    final t = progress.value;
    final byWindow = flight == null && !covered;
    final opening = byWindow && motion == PageMotion.open;
    final closing = byWindow && motion == PageMotion.close;
    final view = PageWindow.at(
      size: size,
      origin: window,
      // Раскрывается с разгоном и мягкой посадкой, сворачивается зеркально.
      openness: switch (motion) {
        PageMotion.open => Curves.easeInOutCubicEmphasized.transform(t),
        PageMotion.close => 1 - Curves.easeInOutCubicEmphasized.transform(t),
        _ => 1,
      },
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        if (leaving != null && byWindow && !closing) _old(size, t),
        PageWindowView(
          window: opening ? view : PageWindow.full(size),
          ground: opening ? ground : null,
          moving: opening,
          child: IgnorePointer(
            ignoring: motion != null,
            child: Opacity(
              opacity: byWindow
                  ? _arrival(t)
                  : covered
                      ? 1
                      : 0,
              child: Transform.translate(
                offset: Offset(_arrivalShift(t) * size.width, 0),
                child: page,
              ),
            ),
          ),
        ),
        if (leaving != null && closing)
          IgnorePointer(
            child: PageWindowView(
              window: view,
              ground: ground,
              moving: true,
              child: Opacity(
                opacity: 1 - const Interval(0.15, 0.6).transform(t),
                child: RawImage(image: leaving, fit: BoxFit.fill),
              ),
            ),
          ),
        if (covered) ...[
          RawImage(image: ground, fit: BoxFit.fill),
          RawImage(image: leaving, fit: BoxFit.fill),
        ],
        if (flight case final flight?)
          IgnorePointer(
            child: CustomPaint(
              painter: SheetFlightPainter(
                progress: progress,
                flight: flight,
                ground: ground,
                paper: paperColorOf(context),
              ),
            ),
          ),
      ],
    );
  }

  /// Старая страница под новой.
  Widget _old(Size size, double t) {
    final image = RawImage(image: leaving, fit: BoxFit.fill);
    if (motion == PageMotion.open) {
      return Opacity(
        opacity: 1 - const Interval(0.1, 0.8).transform(t),
        child: image,
      );
    }
    final gone = Curves.easeInOutCubic.transform(t);
    return Opacity(
      opacity: 1 - const Interval(0, 0.45).transform(t),
      child: Transform.translate(
        offset: Offset(-_side * _shift * gone * size.width, 0),
        child: image,
      ),
    );
  }

  double get _side => motion == PageMotion.toNextSection ? 1 : -1;

  double _arrivalShift(double t) => motion?.isShift ?? false
      ? _side * _shift * (1 - Curves.easeOutCubic.transform(t))
      : 0;

  double _arrival(double t) => switch (motion) {
        null => 1,
        PageMotion.open => const Interval(0.12, 0.5).transform(t),
        PageMotion.close => const Interval(0.1, 0.7).transform(t),
        _ => const Interval(0.18, 0.7).transform(t),
      };
}
