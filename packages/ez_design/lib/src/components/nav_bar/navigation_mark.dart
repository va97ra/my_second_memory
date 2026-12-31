import 'package:flutter/material.dart';

import 'nav_bar_item.dart';
import 'nav_bar_metrics.dart';

/// Светящаяся черта над выбранным разделом. Одна на панель: она переезжает от
/// раздела к разделу и по дороге меняет цвет.
class NavigationMark extends StatelessWidget {
  const NavigationMark({
    required this.items,
    required this.selectedIndex,
    super.key,
  });

  final List<NavBarItem> items;

  /// `null` — открыт инструмент верхней панели, и черта гаснет на месте.
  final int? selectedIndex;

  @override
  Widget build(BuildContext context) {
    final index = selectedIndex;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 280);
    final color = index == null ? null : items[index].section.color(context);
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: index == null ? 0 : 1,
        duration: duration,
        child: AnimatedAlign(
          alignment: Alignment(
            items.length < 2 ? 0 : (index ?? 0) * 2 / (items.length - 1) - 1,
            -1,
          ),
          duration: duration,
          curve: Curves.easeOutBack,
          child: FractionallySizedBox(
            widthFactor: 1 / items.length,
            child: Center(
              heightFactor: 1,
              child: Transform.translate(
                // Прижата к самой кромке панели, а не к ряду кнопок в ней.
                offset: Offset(0, -NavBarMetrics.padding.top),
                child: AnimatedContainer(
                  duration: duration,
                  width: NavBarMetrics.mark.width,
                  height: NavBarMetrics.mark.height,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(4),
                    ),
                    boxShadow: [
                      if (color != null)
                        BoxShadow(color: color, blurRadius: 12),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
