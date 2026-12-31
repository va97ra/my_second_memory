import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'nav_bar_item.dart';
import 'nav_bar_metrics.dart';
import 'navigation_item_button.dart';
import 'navigation_mark.dart';

/// Один ряд равных кнопок. Длинная подпись меняет раскладку всей панели,
/// поэтому у соседних кнопок одинаковый кегль и общая базовая линия.
class AppNavigationItems extends StatelessWidget {
  const AppNavigationItems({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    required this.keyPrefix,
    this.marked = false,
    super.key,
  });

  final List<NavBarItem> items;
  final int? selectedIndex;
  final ValueChanged<int> onSelected;
  final String keyPrefix;

  /// Светится ли черта над открытым разделом.
  final bool marked;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final label = theme.navigationBarTheme.labelTextStyle
            ?.resolve(const {WidgetState.selected}) ??
        theme.textTheme.labelSmall!;
    final size = label.fontSize ?? 12;
    final scaled = MediaQuery.textScalerOf(context).scale(size);
    final target = math.min(scaled, 14.0);
    final longest = _longestLabel(context, label.copyWith(fontSize: target));
    return LayoutBuilder(builder: (context, box) {
      final cell = box.maxWidth / items.length;
      final inline = cell >= longest + 56;
      final available = math.max(0.0, cell - NavBarMetrics.labelInset);
      final fontSize =
          longest > available ? target * available / longest : target;
      final row = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < items.length; index++)
            Expanded(
              child: NavigationItemButton(
                key: ValueKey('${keyPrefix}_${items[index].id}'),
                item: items[index],
                selected: index == selectedIndex,
                inline: inline,
                fontSize: fontSize,
                onTap: () => onSelected(index),
              ),
            ),
        ],
      );
      if (!marked) return row;
      return Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          row,
          NavigationMark(items: items, selectedIndex: selectedIndex),
        ],
      );
    });
  }

  double _longestLabel(BuildContext context, TextStyle style) {
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      maxLines: 1,
    );
    var widest = 0.0;
    for (final item in items) {
      painter.text = TextSpan(text: item.label, style: style);
      painter.layout();
      widest = math.max(widest, painter.width);
    }
    painter.dispose();
    return widest.ceilToDouble();
  }
}
