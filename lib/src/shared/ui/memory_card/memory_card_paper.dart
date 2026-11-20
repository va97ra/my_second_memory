import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Лист, на котором лежит запись: форма, фон и граница.
///
/// Лист бумажный во всех темах, цвет у него своей темы: см. `PaperSheet` и
/// правило в `docs/layout.md`. Форма тоже от темы: в блокноте лист вырван
/// из тетради и рисует рваный край сам, в остальных это ровный прямоугольник,
/// и границу ему кладут сверху.
class MemoryCardPaper extends StatelessWidget {
  const MemoryCardPaper({
    super.key,
    required this.cardKey,
    required this.variantKey,
    required this.borderColor,
    required this.height,
    required this.margin,
    required this.child,
  });

  final Key cardKey;

  /// Ключ, по которому выбирается рисунок разрыва: у одной записи он всегда
  /// один и тот же.
  final String variantKey;

  final Color borderColor;
  final double height;
  final EdgeInsetsGeometry margin;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final notebook = NotebookVisuals.maybeOf(context);
    final roundedBorder = BorderRadius.circular(8);

    return PaperSheet(
      child: Padding(
        padding: margin,
        child: Material(
          color: paperColorOf(context),
          elevation: 6,
          shadowColor: shadowColor(context),
          surfaceTintColor: Colors.transparent,
          shape: notebook == null
              ? RoundedRectangleBorder(borderRadius: roundedBorder)
              : TornPaperShapeBorder(
                  variant: TornPaperShapeBorder.stableVariant(variantKey),
                  side: BorderSide(color: borderColor, width: 1),
                ),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            key: cardKey,
            height: height,
            child: Ink(
              decoration: surface(
                context,
                PaperSheet.pageIsNotebook(context) ? null : roundedBorder,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  child,
                  if (notebook == null)
                    IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: roundedBorder,
                          border: Border.all(color: borderColor),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Цвет тени листка в этой теме.
  static Color shadowColor(BuildContext context) {
    if (NotebookVisuals.maybeOf(context) != null) {
      return AppPalette.black.withValues(alpha: 0.6);
    }
    return Theme.of(context).brightness == Brightness.dark
        ? Colors.black.withValues(alpha: 0.68)
        : AppPalette.black.withValues(alpha: 0.3);
  }

  /// Фон листка: бумага своей темы с зерном.
  static BoxDecoration surface(BuildContext context, BorderRadius? radius) =>
      paperDecoration(context, radius: radius);
}
