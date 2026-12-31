import 'package:flutter/material.dart';

import '../tokens/app_palette.dart';
import 'notebook/notebook_assets.dart';
import 'notebook/notebook_visuals.dart';

/// Одна тень у листков и шкалы переноса.
Color paperShadowColor(BuildContext context) {
  if (NotebookVisuals.maybeOf(context) != null) {
    return AppPalette.black.withValues(alpha: 0.6);
  }
  return Theme.of(context).brightness == Brightness.dark
      ? Colors.black.withValues(alpha: 0.68)
      : AppPalette.black.withValues(alpha: 0.3);
}

/// Угол листа. Бумагу режут ножом: скруглённый угол превращает её в плашку.
const paperRadius = BorderRadius.all(Radius.circular(2.5));

/// Цвет листа в этой теме.
Color paperColorOf(BuildContext context) =>
    NotebookVisuals.maybeOf(context)?.cardSurface ?? AppPalette.paper;

/// Лист с зерном: цвет своей темы и рисунок бумаги поверх.
///
/// Своего цвета у зерна нет, только свет и тень волокон, поэтому оно одно на
/// светлую и тёмную бумагу и на цветную полосу карточки ([color]). [tint]
/// подкрашивает сам лист, а зерно ложится сверху и остаётся видно. Плитка
/// везде одного размера: растянутая на лист, она шла бы крупными пятнами.
BoxDecoration paperDecoration(
  BuildContext context, {
  Color? color,
  Color? tint,
  BorderRadius? radius,
  List<BoxShadow>? boxShadow,
}) {
  final sheet = color ?? paperColorOf(context);
  return BoxDecoration(
    color: tint == null ? sheet : Color.alphaBlend(tint, sheet),
    image: DecorationImage(
      image: const AssetImage(NotebookAssets.paper),
      repeat: ImageRepeat.repeat,
      alignment: Alignment.topLeft,
      scale: NotebookAssets.grain,
      opacity: paperGrainOf(context),
    ),
    borderRadius: radius,
    boxShadow: boxShadow,
  );
}

/// Насколько видно зерно. На тёмном светлые волокна заметнее, и их меньше.
double paperGrainOf(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? 0.13 : 0.15;
