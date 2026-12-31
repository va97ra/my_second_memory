import 'package:flutter/material.dart';

import '../tokens/app_palette.dart';
import '../tokens/readable_ink.dart';
import 'app_theme_colors.dart';
import 'surface_palette.dart';

/// Раздел приложения. У каждого свой цвет: им горит выбранная вкладка, живая
/// строка шапки, главная кнопка страницы и свет на коже.
enum AppSection {
  calendar,
  feed,
  notes,
  shopping,
  settings,
  calculator,
  finance,
  converter,
  accounts;

  /// Чистый цвет раздела: заливки, полосы, свет.
  Color color(BuildContext context) {
    final colors = AppThemeColors.of(context);
    return switch (this) {
      calendar || settings => colors[AppColorRole.accent],
      feed => AppPalette.cyan,
      notes => colors[AppColorRole.note],
      shopping => colors[AppColorRole.purchase],
      calculator => AppPalette.orange,
      finance => AppPalette.income,
      converter => AppPalette.violet,
      accounts => AppPalette.account,
    };
  }

  /// Тот же цвет для текста и значков прямо на коже: на серебре голубой и
  /// жёлтый без этого не прочитать.
  Color ink(BuildContext context) =>
      inkOn(context, AppSurfacePalette.of(context).navigationSurface);

  /// Тот же цвет для текста и значков на [surface].
  Color inkOn(BuildContext context, Color surface) =>
      legibleOn(color(context), surface);

  /// Крышка и подпись клавиши. Включённая [lit] подсвечена цветом раздела.
  ({Color face, Color ink}) keyColors(
    BuildContext context, {
    required bool lit,
  }) {
    final colors = Theme.of(context).colorScheme;
    if (!lit) return (face: colors.surface, ink: colors.onSurface);
    final face = Color.lerp(colors.surface, color(context), _keyGlow)!;
    return (face: face, ink: inkOn(context, face));
  }

  static const _keyGlow = 0.2;
}

/// Какой раздел открыт. Ставит оболочка, а шапка, свет и главная кнопка
/// страницы спрашивают. Окна и листы, открытые со страницы, — её же раздел.
class SectionScope extends InheritedTheme {
  const SectionScope({
    required this.section,
    required super.child,
    super.key,
  });

  final AppSection section;

  static AppSection of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SectionScope>()?.section ??
      AppSection.calendar;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      SectionScope(section: section, child: child);

  @override
  bool updateShouldNotify(SectionScope oldWidget) =>
      oldWidget.section != section;
}
