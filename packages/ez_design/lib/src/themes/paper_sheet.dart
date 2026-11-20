import 'package:flutter/material.dart';

import '../tokens/app_palette.dart';
import 'notebook/notebook_assets.dart';
import 'notebook/notebook_visuals.dart';

/// Лист бумаги на странице.
///
/// Где по смыслу пишут и читают записанное — запись в ленте, записка, день
/// календаря, редактор, — там лист, лежащий на коже. Лист своей темы: в
/// светлой он светлый с тёмными чернилами, в тёмной — тёмный графит со
/// светлыми (решение владельца 20 ноября 2026: белый лист на чёрной коже бил
/// по глазам в темноте). Правило записано в `docs/layout.md`.
class PaperSheet extends StatelessWidget {
  const PaperSheet({required this.child, super.key});

  final Widget child;

  /// Была ли страница под листом блокнотной.
  ///
  /// Форма листа от страницы зависит — в блокноте он вырван из тетради, в
  /// остальных темах ровный.
  static bool pageIsNotebook(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_PaperPage>()?.notebook ??
        NotebookVisuals.maybeOf(context) != null;
  }

  @override
  Widget build(BuildContext context) {
    return _PaperPage(
      notebook: Theme.of(context).extension<NotebookVisuals>() != null,
      child: child,
    );
  }
}

/// Цвет листа в этой теме.
Color paperColorOf(BuildContext context) =>
    NotebookVisuals.maybeOf(context)?.cardSurface ?? AppPalette.paper;

/// Лист с зерном: цвет своей темы и рисунок бумаги поверх.
///
/// Рисунок светлый, поэтому на тёмном листе он еле заметен: иначе зерно
/// высветлило бы лист обратно до серого.
BoxDecoration paperDecoration(
  BuildContext context, {
  BorderRadius? radius,
  String asset = NotebookAssets.paper,
  List<BoxShadow>? boxShadow,
}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    color: paperColorOf(context),
    image: DecorationImage(
      image: AssetImage(asset),
      fit: BoxFit.cover,
      opacity: dark ? 0.06 : 0.5,
    ),
    borderRadius: radius,
    boxShadow: boxShadow,
  );
}

class _PaperPage extends InheritedWidget {
  const _PaperPage({required this.notebook, required super.child});

  final bool notebook;

  @override
  bool updateShouldNotify(_PaperPage oldWidget) =>
      oldWidget.notebook != notebook;
}
