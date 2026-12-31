import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import 'windows_phone_geometry.dart';

/// Корпус вокруг экрана: металл, чёрное стекло, вырез с камерой и боковые
/// кнопки. Экран посередине остаётся прозрачным, поэтому корпус лежит поверх
/// приложения и сам закругляет ему углы.
class WindowsPhoneBodyPainter extends CustomPainter {
  WindowsPhoneBodyPainter(
      {required this.instance, required this.metal, required this.density});

  static final shader = ShaderAsset(AppTextures.phoneBody);

  final ui.FragmentShader? instance;
  final Color metal;
  final double density;

  @override
  void paint(Canvas canvas, Size size) {
    final shader = instance;
    if (shader == null) return _paintPlain(canvas, size);
    final numbers = [
      size.width,
      size.height,
      1 / density,
      windowsPhoneSideButtonsOutset,
      windowsPhoneBodyRadius,
      windowsPhoneRim,
      windowsPhoneBezel,
      size.width / 2,
      _island(size).center.dy,
      windowsPhoneIslandWidth / 2,
      windowsPhoneIslandHeight / 2,
      metal.r,
      metal.g,
      metal.b,
    ];
    for (final (index, number) in numbers.indexed) {
      shader.setFloat(index, number);
    }
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  static Rect _island(Size size) => Rect.fromLTWH(
        (size.width - windowsPhoneIslandWidth) / 2,
        windowsPhoneBezel + windowsPhoneIslandTop,
        windowsPhoneIslandWidth,
        windowsPhoneIslandHeight,
      );

  void _paintPlain(Canvas canvas, Size size) {
    RRect ring(double inset) => RRect.fromRectAndRadius(
          Rect.fromLTWH(
            windowsPhoneSideButtonsOutset,
            0,
            math.max(0, size.width - windowsPhoneSideButtonsOutset * 2),
            size.height,
          ).deflate(inset),
          Radius.circular(windowsPhoneBodyRadius - inset),
        );
    final black = Paint()..color = const Color(0xFF030304);
    canvas
      ..drawDRRect(ring(0), ring(windowsPhoneRim), Paint()..color = metal)
      ..drawDRRect(ring(windowsPhoneRim), ring(windowsPhoneBezel), black)
      ..drawRRect(
        RRect.fromRectAndRadius(
          _island(size),
          const Radius.circular(windowsPhoneIslandHeight / 2),
        ),
        black,
      );
  }

  @override
  bool shouldRepaint(WindowsPhoneBodyPainter old) =>
      old.instance != instance || old.metal != metal || old.density != density;
}
