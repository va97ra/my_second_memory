import 'package:flutter/material.dart';

import 'lit_ink.dart';

/// Окно табло: чёрная рамка, утопленное тёмное стекло и отблеск на нём.
/// Одинаково в обеих темах — табло светится само.
class LitGlass extends StatelessWidget {
  const LitGlass({required this.child, super.key});

  final Widget child;

  /// Ширина рамки вокруг стекла.
  static const frame = 5.0;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: const _GlassPainter(),
        foregroundPainter: const _GlarePainter(),
        child: Padding(
          padding: const EdgeInsets.all(frame),
          child: Theme(
            // Поле, курсор и выделение внутри табло светятся, как цифры.
            data: ThemeData(
              brightness: Brightness.dark,
              colorScheme: ColorScheme.fromSeed(
                seedColor: LitInk.body,
                brightness: Brightness.dark,
              ),
              textSelectionTheme: const TextSelectionThemeData(
                cursorColor: LitInk.core,
                selectionColor: Color(0x5500C9A4),
                selectionHandleColor: LitInk.body,
              ),
            ),
            child: child,
          ),
        ),
      );
}

RRect _pane(Size size) => RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(LitGlass.frame),
      const Radius.circular(6),
    );

class _GlassPainter extends CustomPainter {
  const _GlassPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final frame =
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10));
    final pane = _pane(size);
    canvas
      ..drawRRect(
        frame.shift(const Offset(0, 1)),
        Paint()..color = const Color(0x55FFFFFF),
      )
      ..drawRRect(
        frame,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF34363A), Color(0xFF17181A), Color(0xFF0C0D0E)],
            stops: [0, 0.18, 1],
          ).createShader(frame.outerRect),
      )
      ..drawRRect(
        pane,
        Paint()
          ..shader = const RadialGradient(
            radius: 1.1,
            colors: [Color(0xFF06201B), Color(0xFF020A09)],
          ).createShader(pane.outerRect),
      )
      // Стекло утоплено: рамка сверху бросает на него тень.
      ..save()
      ..clipRRect(pane)
      ..drawRRect(
        pane.inflate(3).shift(const Offset(0, 2)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..color = const Color(0xCC000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      )
      ..restore()
      ..drawRRect(
        pane,
        Paint()
          ..style = PaintingStyle.stroke
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF000000), Color(0x66FFFFFF)],
          ).createShader(pane.outerRect),
      );
  }

  @override
  bool shouldRepaint(_GlassPainter oldDelegate) => false;
}

/// Окно комнаты в стекле: слева сверху, как у остальных поверхностей.
class _GlarePainter extends CustomPainter {
  const _GlarePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final pane = _pane(size);
    final glare = Path()
      ..moveTo(pane.left, pane.top)
      ..lineTo(pane.left + pane.width * 0.46, pane.top)
      ..lineTo(pane.left + pane.width * 0.46 - pane.height * 0.8, pane.bottom)
      ..lineTo(pane.left, pane.bottom)
      ..close();
    canvas
      ..save()
      ..clipRRect(pane)
      ..drawPath(
        glare,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomCenter,
            colors: [Color(0x1AFFFFFF), Color(0x04FFFFFF)],
          ).createShader(pane.outerRect),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_GlarePainter oldDelegate) => false;
}
