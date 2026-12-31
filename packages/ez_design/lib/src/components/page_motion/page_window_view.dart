import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'page_window.dart';

/// Кладка окна: лист из той же кожи с кромкой и тенью и страница на нём,
/// ужатая до ширины окна.
class PageWindowView extends StatelessWidget {
  const PageWindowView({
    required this.window,
    required this.ground,
    required this.moving,
    required this.child,
    super.key,
  });

  final PageWindow window;
  final ui.Image? ground;
  final bool moving;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, box) => CustomPaint(
        painter: moving
            ? _PlatePainter(
                window: window,
                ground: ground,
                card: colors.surface,
                edge: colors.outline,
              )
            : null,
        child: ClipRRect(
          clipper: _WindowClipper(window),
          clipBehavior: moving ? Clip.antiAlias : Clip.none,
          child: Transform(
            transform: Matrix4.translationValues(
              window.rect.left,
              window.rect.top,
              0,
            )..scaleByDouble(
                window.rect.width / box.maxWidth,
                window.rect.width / box.maxWidth,
                1,
                1,
              ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _WindowClipper extends CustomClipper<RRect> {
  const _WindowClipper(this.window);

  final PageWindow window;

  @override
  RRect getClip(Size size) => window.shape;

  @override
  bool shouldReclip(_WindowClipper oldClipper) =>
      oldClipper.window.rect != window.rect;
}

class _PlatePainter extends CustomPainter {
  const _PlatePainter({
    required this.window,
    required this.ground,
    required this.card,
    required this.edge,
  });

  final PageWindow window;
  final ui.Image? ground;
  final Color card;
  final Color edge;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = window.shape;
    final presence = window.presence;
    // Лист приподнят, только пока он меньше страницы.
    final lift = (1 - window.openness) * presence;
    canvas.drawRRect(
      shape.shift(Offset(0, 10 * lift)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.5 * lift)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.save();
    canvas.clipRRect(shape);
    final fill = Paint()..color = Colors.black.withValues(alpha: presence);
    if (ground case final ground?) {
      canvas.drawImageRect(
        ground,
        Offset.zero & Size(ground.width.toDouble(), ground.height.toDouble()),
        Offset.zero & size,
        fill,
      );
    } else {
      canvas.drawRect(Offset.zero & size, fill..color = card);
    }
    // Цвет карточки сходит с листа по мере того, как он становится страницей.
    canvas.drawRect(
      window.rect,
      Paint()..color = card.withValues(alpha: (1 - window.openness) * presence),
    );
    canvas.restore();
    canvas.drawRRect(
      shape.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = edge.withValues(alpha: lift.clamp(0, 1)),
    );
  }

  @override
  bool shouldRepaint(_PlatePainter old) =>
      old.window.rect != window.rect ||
      old.ground != ground ||
      old.card != card;
}
