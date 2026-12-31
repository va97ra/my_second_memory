import 'package:flutter/material.dart';

import 'material_press.dart';
import 'press_pulse.dart';

/// Кнопка Material слышит палец, а её содержимое при нажатии сжимается. Эффект
/// подключается темой, и новые кнопки получают его без правок.
ButtonStyle _withPulse(ButtonStyle? style) =>
    (style ?? const ButtonStyle()).copyWith(
      backgroundBuilder: heardPress(style?.backgroundBuilder),
      foregroundBuilder: (context, states, child) => Builder(
        builder: (context) => PressPulse(
          pressed: MaterialPress.of(context),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );

/// Тема, в которой кнопки отвечают на палец сжатием.
ThemeData withPressPulse(ThemeData theme) => theme.copyWith(
      filledButtonTheme: FilledButtonThemeData(
        style: _withPulse(theme.filledButtonTheme.style),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: _withPulse(theme.outlinedButtonTheme.style),
      ),
      textButtonTheme: TextButtonThemeData(
        style: _withPulse(theme.textButtonTheme.style),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: _withPulse(theme.elevatedButtonTheme.style),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: _withPulse(theme.iconButtonTheme.style),
      ),
    );
