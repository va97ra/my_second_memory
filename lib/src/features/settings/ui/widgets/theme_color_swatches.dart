import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Готовые цвета одним нажатием: белый, кремовый, серый и другие спокойные,
/// которых на полосе с радугой нет.
class ThemeColorSwatches extends StatelessWidget {
  const ThemeColorSwatches({
    super.key,
    required this.colors,
    required this.selected,
    required this.onSelected,
  });

  /// Бумага дня: от белой до чёрной.
  static const papers = [
    AppPalette.paperDay,
    Color(0xFFF4E6C1),
    Color(0xFFD6E6F5),
    Color(0xFFD7EEDC),
    Color(0xFF8C90A0),
    AppPalette.darkPaperDay,
  ];

  /// Рамка: белая, золото, серебро, цветные и чёрная.
  static const frames = [
    AppPalette.paperDay,
    Color(0xFFD4A640),
    Color(0xFFB9BEC9),
    AppPalette.magenta,
    AppPalette.cyan,
    Color(0xFF17161B),
  ];

  final List<Color> colors;
  final Color selected;
  final ValueChanged<Color> onSelected;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (final (index, color) in colors.indexed)
            Expanded(
              child: Semantics(
                button: true,
                selected: color == selected,
                label: '${index + 1}',
                child: NotebookPressable(
                  key: ValueKey('theme_swatch_$index'),
                  onTap: () => onSelected(color),
                  child: SizedBox(
                    height: 44,
                    child: Center(child: _paper(context, color)),
                  ),
                ),
              ),
            ),
        ],
      );

  Widget _paper(BuildContext context, Color color) => DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
          ),
        ),
        child: SizedBox(
          width: 34,
          height: 28,
          child: color == selected
              ? Icon(AppIcons.check, size: 18, color: readableInkOn(color))
              : null,
        ),
      );
}
