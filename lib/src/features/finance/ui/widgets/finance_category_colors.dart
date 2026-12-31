import 'package:ez_design/ez_design.dart';
import 'package:flutter/widgets.dart';

/// Цвета категорий по порядку, от самой крупной. Рядом всегда стоит название,
/// поэтому повтор цвета после восьмой никого не обманет.
Color financeCategoryColor(int index) => _colors[index % _colors.length];

const _colors = [
  AppPalette.violet,
  AppPalette.cyan,
  AppPalette.amber,
  AppPalette.magenta,
  AppPalette.turquoise,
  AppPalette.orange,
  AppPalette.account,
  AppPalette.income,
];
