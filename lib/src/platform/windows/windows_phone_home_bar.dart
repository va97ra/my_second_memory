import 'package:flutter/material.dart';

import 'windows_phone_geometry.dart';

/// Черта внизу экрана: за неё удобно взять окно и перетащить.
class WindowsPhoneHomeBar extends StatelessWidget {
  const WindowsPhoneHomeBar({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: windowsPhoneHomeHeight,
        child: Center(
          child: Container(
            width: 136,
            height: 5,
            decoration: ShapeDecoration(
              shape: const StadiumBorder(),
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.78),
            ),
          ),
        ),
      );
}
