import 'dart:async';
import 'dart:math' as math;

import 'package:ez_design/ez_design.dart' show ShaderBuilder;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'windows_desktop.dart';
import 'windows_phone_body_painter.dart';
import 'windows_phone_geometry.dart';
import 'windows_phone_home_bar.dart';
import 'windows_phone_status_bar.dart';

/// Окно на Windows — телефон: экран приложения в корпусе.
///
/// Корпус нарисован здесь, а не взят картинкой: он свой, без чужой марки, и
/// подстраивается под окно, если рабочий стол меньше телефона. Системного
/// заголовка у окна нет, поэтому корпус, строка часов и черта внизу — ручки
/// для перетаскивания. Всё вне корпуса прозрачно.
class WindowsPhoneFrame extends StatelessWidget {
  const WindowsPhoneFrame({
    required this.child,
    this.enabled,
    this.platform,
    super.key,
  });

  final Widget child;

  /// Рисовать ли корпус; по умолчанию — только в окне Windows.
  final bool? enabled;

  /// Окно, которым управляют кнопки корпуса; по умолчанию — настоящее.
  final WindowsDesktopPlatform? platform;

  /// Где экран внутри окна.
  static const screenInsets = EdgeInsets.symmetric(
    horizontal: windowsPhoneBezel + windowsPhoneSideButtonsOutset,
    vertical: windowsPhoneBezel,
  );

  /// Сверху и снизу экрана места приложения нет: там часы и черта. Оно
  /// обходит их так же, как на настоящем телефоне.
  static const _taken = EdgeInsets.only(
    top: windowsPhoneStatusHeight,
    bottom: windowsPhoneHomeHeight,
  );

  static const _silver = Color(0xFFBFC1C7);
  static const _graphite = Color(0xFF4B4C52);

  /// Приложение в своём окне на Windows. Нужны оба признака: окно умеет
  /// только Windows-сборка (в браузере на Windows его нет), а внешний вид
  /// решает целевая платформа — в тестах она телефонная, на какой бы машине
  /// их ни гоняли, и экраны проверяются без корпуса.
  static bool get isWindowsWindow =>
      windowsDesktopPlatform.isSupported &&
      defaultTargetPlatform == TargetPlatform.windows;

  @override
  Widget build(BuildContext context) {
    if (!(enabled ?? isWindowsWindow)) return child;

    final window = platform ?? windowsDesktopPlatform;
    final media = MediaQuery.of(context);
    final screen = Size(
      math.max(0, media.size.width - screenInsets.horizontal),
      math.max(0, media.size.height - screenInsets.vertical),
    );
    final place = screenInsets.topLeft & screen;
    final dark = Theme.of(context).brightness == Brightness.dark;
    void drag(DragStartDetails _) => unawaited(window.startWindowDrag());

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            key: const ValueKey('windows_phone_body'),
            behavior: HitTestBehavior.opaque,
            onPanStart: drag,
          ),
        ),
        Positioned.fromRect(
          rect: place,
          // Приложение видит экран телефона, а не окно с корпусом: от размера
          // экрана считаются раскладки и доли листов.
          child: MediaQuery(
            data: media.copyWith(
              size: screen,
              padding: _taken,
              viewPadding: _taken,
            ),
            child: ClipRRect(
              key: const ValueKey('windows_phone_screen'),
              // Точный край рисует корпус: углы экрана прячутся под его стекло.
              borderRadius: BorderRadius.circular(
                windowsPhoneBodyRadius / 2,
              ),
              child: child,
            ),
          ),
        ),
        Positioned.fromRect(
          rect: place,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: drag,
                child: WindowsPhoneStatusBar(window: window),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: drag,
                child: const WindowsPhoneHomeBar(),
              ),
            ],
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: ShaderBuilder(
                asset: WindowsPhoneBodyPainter.shader,
                builder: (context, shader) => CustomPaint(
                  isComplex: true,
                  painter: WindowsPhoneBodyPainter(
                    instance: shader,
                    metal: dark ? _graphite : _silver,
                    density: media.devicePixelRatio,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
