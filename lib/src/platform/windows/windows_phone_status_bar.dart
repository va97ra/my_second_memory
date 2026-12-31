import 'dart:async';

import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';

import 'windows_desktop.dart';
import 'windows_phone_clock.dart';
import 'windows_phone_geometry.dart';
import 'windows_phone_window_button.dart';

/// Верх экрана: слева от камеры часы, справа вместо значков связи — кнопки
/// окна. За эту строку, как и за корпус, окно перетаскивают.
class WindowsPhoneStatusBar extends StatelessWidget {
  const WindowsPhoneStatusBar({required this.window, super.key});

  final WindowsDesktopPlatform window;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return SizedBox(
      height: windowsPhoneStatusHeight,
      child: Row(
        children: [
          const Expanded(child: Center(child: WindowsPhoneClock())),
          const SizedBox(width: windowsPhoneIslandWidth),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                WindowsPhoneWindowButton(
                  key: const ValueKey('windows_phone_minimize'),
                  icon: Icons.remove_rounded,
                  label: strings.windowMinimize,
                  onTap: () => unawaited(window.minimizeWindow()),
                ),
                WindowsPhoneWindowButton(
                  key: const ValueKey('windows_phone_close'),
                  icon: Icons.close_rounded,
                  label: strings.windowClose,
                  onTap: () => unawaited(window.closeWindow()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
