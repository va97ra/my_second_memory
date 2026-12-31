import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Поле закупки — строка на листе: линейка под словом, без рамки. Где пишут,
/// линейка темнеет до чернил раздела.
InputDecoration shoppingFieldLine(BuildContext context) {
  final colors = Theme.of(context).colorScheme;
  UnderlineInputBorder line(Color color, [double width = 1]) =>
      UnderlineInputBorder(borderSide: BorderSide(color: color, width: width));
  return InputDecoration(
    isDense: true,
    filled: false,
    contentPadding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
    border: line(AppPalette.writingLine),
    enabledBorder: line(AppPalette.writingLine),
    focusedBorder: line(SectionScope.of(context).color(context), 2),
    errorBorder: line(colors.error),
    focusedErrorBorder: line(colors.error, 2),
    errorMaxLines: 3,
  );
}
