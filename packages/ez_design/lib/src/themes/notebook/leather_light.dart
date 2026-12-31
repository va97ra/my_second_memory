import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../tokens/app_textures.dart';
import '../../tokens/shader_asset.dart';
import '../app_section.dart';
import 'daylight.dart';
import 'notebook_assets.dart';

/// Свет раздела, падающий на кожу у верха страницы.
///
/// Цвет — раздела, место — по часам. Меняется при смене раздела и при
/// возвращении в приложение: плавно, но не бесконечно, чтобы открытая страница
/// не тратила батарею.
class LeatherLight extends StatefulWidget {
  const LeatherLight({super.key});

  /// Докуда достаёт свет, dp.
  static const reach = Size(440, 320);

  @override
  State<LeatherLight> createState() => _LeatherLightState();
}

class _LeatherLightState extends State<LeatherLight>
    with SingleTickerProviderStateMixin {
  static final _light = ShaderAsset(AppTextures.leatherLight);
  static const _duration = Duration(milliseconds: 530);

  late final AnimationController _change =
      AnimationController(vsync: this, duration: _duration, value: 1);
  late final AppLifecycleListener _lifecycle =
      AppLifecycleListener(onResume: () => _moveTo(_color));

  Daylight _fromSun = Daylight.at(DateTime.now());
  late Daylight _sun = _fromSun;
  Color _fromColor = const Color(0x00000000);
  Color _color = const Color(0x00000000);

  @override
  void initState() {
    super.initState();
    _lifecycle;
    if (_LeatherRelief.ready == null) {
      unawaited(_LeatherRelief.load().then((_) {
        if (mounted) setState(() {});
      }));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final color = SectionScope.of(context).color(context);
    if (color == _color) return;
    // Первое появление не вспыхивает: странице ещё не с чего меняться.
    if (_color.a == 0) _color = color;
    _moveTo(color);
  }

  void _moveTo(Color color) {
    final sun = Daylight.at(DateTime.now());
    final t = Curves.easeInOut.transform(_change.value);
    _fromColor = Color.lerp(_fromColor, _color, t)!;
    if (_fromColor.a == 0) _fromColor = color;
    _fromSun = _sunAt(t);
    _color = color;
    _sun = sun;
    if (MediaQuery.disableAnimationsOf(context) ||
        (_fromColor == color && _fromSun == sun)) {
      _change.value = 1;
    } else {
      _change.forward(from: 0);
    }
  }

  Daylight _sunAt(double t) => Daylight(
        x: ui.lerpDouble(_fromSun.x, _sun.x, t)!,
        strength: ui.lerpDouble(_fromSun.strength, _sun.strength, t)!,
      );

  @override
  void dispose() {
    _lifecycle.dispose();
    _change.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ShaderBuilder(
        asset: _light,
        builder: (context, shader) => CustomPaint(
          painter: _LeatherLightPainter(
            animation: _change,
            from: _fromColor,
            to: _color,
            sunAt: _sunAt,
            dark: Theme.of(context).brightness == Brightness.dark,
            light: shader,
            relief: _LeatherRelief.ready,
          ),
          child: const SizedBox.expand(),
        ),
      );
}

/// Карта высот кожи общая для всех страниц.
abstract final class _LeatherRelief {
  static ui.Image? ready;
  static Future<void>? _loading;

  static Future<void> load() => _loading ??= _load();

  static Future<void> _load() async {
    try {
      final completer = Completer<ui.Image>();
      final stream = const AssetImage(AppTextures.leatherRelief)
          .resolve(ImageConfiguration.empty);
      late final ImageStreamListener listener;
      listener = ImageStreamListener(
        (info, _) {
          stream.removeListener(listener);
          completer.complete(info.image);
        },
        onError: (error, trace) {
          stream.removeListener(listener);
          completer.completeError(error, trace);
        },
      );
      stream.addListener(listener);
      ready = await completer.future;
    } catch (_) {
      // Без карты высот свет ложится гладким пятном: страница от этого не ломается.
      _loading = null;
    }
  }
}

class _LeatherLightPainter extends CustomPainter {
  _LeatherLightPainter({
    required this.animation,
    required this.from,
    required this.to,
    required this.sunAt,
    required this.dark,
    required this.relief,
    required this.light,
  }) : super(repaint: animation);

  /// На тёмной коже свет прибавляется, на светлой цвет ложится краской, и
  /// ему хватает меньшей силы.
  static const _darkStrength = 0.5;
  static const _lightStrength = 0.36;

  final Animation<double> animation;
  final Color from;
  final Color to;
  final Daylight Function(double t) sunAt;
  final bool dark;
  final ui.Image? relief;
  final ui.FragmentShader? light;

  @override
  void paint(Canvas canvas, Size size) {
    final t = Curves.easeInOut.transform(animation.value);
    final sun = sunAt(t);
    final color = Color.lerp(from, to, t)!;
    final strength = sun.strength * (dark ? _darkStrength : _lightStrength);
    // Лампа чуть выше страницы: свет продолжается и на панели инструментов.
    final lamp = Offset(size.width * sun.x, 4);
    final area = Rect.fromLTWH(
      0,
      0,
      size.width,
      (lamp.dy + LeatherLight.reach.height).clamp(0, size.height),
    );
    final paint = Paint()
      ..blendMode = dark ? BlendMode.plus : BlendMode.multiply;

    final texture = relief;
    final shader = light;
    if (texture == null || shader == null) {
      paint
        ..blendMode = BlendMode.srcOver
        ..shader = ui.Gradient.radial(
          lamp,
          LeatherLight.reach.height,
          [color.withValues(alpha: 0.3 * strength), color.withValues(alpha: 0)],
        );
      canvas.drawRect(area, paint);
      return;
    }
    shader
      ..setFloat(0, lamp.dx)
      ..setFloat(1, lamp.dy)
      ..setFloat(2, LeatherLight.reach.width)
      ..setFloat(3, LeatherLight.reach.height)
      ..setFloat(4, color.r)
      ..setFloat(5, color.g)
      ..setFloat(6, color.b)
      ..setFloat(7, strength)
      ..setFloat(8, texture.width / NotebookAssets.grain)
      ..setFloat(9, dark ? 0 : 1)
      ..setImageSampler(0, texture);
    canvas.drawRect(area, paint..shader = shader);
  }

  @override
  bool shouldRepaint(_LeatherLightPainter old) =>
      old.from != from ||
      old.to != to ||
      old.dark != dark ||
      old.relief != relief ||
      old.light != light ||
      old.animation != animation;
}
