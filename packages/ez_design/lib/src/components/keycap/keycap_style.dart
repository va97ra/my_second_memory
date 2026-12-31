import 'package:flutter/material.dart';

import '../../tokens/readable_ink.dart';
import '../material_press.dart';
import '../page_motion/press_origin.dart';
import 'keycap.dart';

/// Вид кнопки Material в виде клавиши. Цвета приходят одной парой: заливка и
/// подпись на ней, — поэтому у выключенной и включённой кнопки один рельеф.
ButtonStyle keycapStyle({
  required Color face,
  Color? ink,
  required Color disabledFace,
  required Color disabledInk,
}) {
  final onFace = ink ?? readableInkOn(face);
  return ButtonStyle(
    backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
    surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
    shadowColor: const WidgetStatePropertyAll(Colors.transparent),
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    elevation: const WidgetStatePropertyAll(0),
    side: const WidgetStatePropertyAll(BorderSide.none),
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled) ? disabledInk : onFace,
    ),
    iconColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled) ? disabledInk : onFace,
    ),
    backgroundBuilder: (context, states, child) => PressOrigin(
      child: Keycap(
        face: states.contains(WidgetState.disabled) ? disabledFace : face,
        pressed: states.contains(WidgetState.pressed),
        enabled: !states.contains(WidgetState.disabled),
        child: child ?? const SizedBox.shrink(),
      ),
    ),
  );
}

/// Клавиша темы [base] с крышкой цвета [face]. Погашенная остаётся прежней:
/// у выключенных кнопок цвета раздела нет.
ButtonStyle keycapInColor(ButtonStyle? base, Color face, {Color? ink}) {
  final onFace = ink ?? readableInkOn(face);
  final lit = keycapStyle(face: face, disabledFace: face, disabledInk: onFace);
  WidgetStateProperty<Color?> inked(WidgetStateProperty<Color?>? own) =>
      WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? own?.resolve(states)
            : onFace,
      );
  return lit
      .copyWith(
        foregroundColor: inked(base?.foregroundColor),
        iconColor: inked(base?.iconColor),
        backgroundBuilder: (context, states, child) {
          final builder = states.contains(WidgetState.disabled)
              ? base?.backgroundBuilder
              : heardPress(lit.backgroundBuilder);
          return builder?.call(context, states, child) ??
              child ??
              const SizedBox.shrink();
        },
      )
      .merge(base);
}
