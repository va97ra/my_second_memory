import 'dart:ui' as ui;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../tokens/app_textures.dart';
import '../../tokens/shader_asset.dart';

/// Крышка клавиши в гнезде. Рисует её шейдер, а пока он не приехал — простая
/// заливка с бортиком.
class KeycapSurface extends CustomPainter {
  KeycapSurface({
    required this.instance,
    required this.face,
    required this.travel,
    required this.radius,
    required this.alive,
    required this.density,
  });

  static final shader = ShaderAsset(AppTextures.keycap);

  /// Насколько крышка поднята над бортиком.
  static const depth = 3.0;

  /// Щель между крышкой и гнездом.
  static const gap = 1.5;

  /// Тень крышки не ложится дальше этого.
  static const _reach = 9.0;

  final ui.FragmentShader? instance;
  final Color face;

  /// Крышка поднята — 0, утоплена — 1.
  final double travel;
  final double radius;
  final bool alive;
  final double density;

  @override
  void paint(Canvas canvas, Size size) {
    final shader = instance;
    if (shader == null) return _paintPlain(canvas, size);
    final numbers = [
      size.width,
      size.height,
      _reach,
      // Круглее, чем круг, крышка не бывает.
      math.min(radius, (size.shortestSide - depth) / 2 - gap),
      gap,
      depth,
      1 / density,
      travel,
      alive ? 1.0 : 0.0,
      face.r,
      face.g,
      face.b,
    ];
    for (final (index, number) in numbers.indexed) {
      shader.setFloat(index, number);
    }
    canvas
      ..save()
      ..translate(-_reach, -_reach)
      ..drawRect(
        Offset.zero & size + const Offset(_reach * 2, _reach * 2),
        Paint()..shader = shader,
      )
      ..restore();
  }

  void _paintPlain(Canvas canvas, Size size) {
    final cap = (Offset.zero & size).deflate(gap);
    RRect shape(double top, double bottom) => RRect.fromRectAndRadius(
          Rect.fromLTRB(cap.left, cap.top + top, cap.right, bottom),
          Radius.circular(radius),
        );
    final sunk = travel * depth;
    canvas
      ..drawRRect(
        shape(sunk, cap.bottom),
        Paint()..color = Color.lerp(face, Colors.black, 0.4)!,
      )
      ..drawRRect(
        shape(sunk, cap.bottom - depth + sunk),
        Paint()..color = face,
      );
  }

  @override
  bool shouldRepaint(KeycapSurface old) =>
      old.instance != instance ||
      old.face != face ||
      old.travel != travel ||
      old.radius != radius ||
      old.alive != alive ||
      old.density != density;
}
