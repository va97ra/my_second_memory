import 'package:flutter/material.dart';

import '../press_feedback.dart';
import '../keycap/keycap.dart';
import '../keycap/keycap_button.dart';
import 'nav_bar_item.dart';
import 'nav_bar_metrics.dart';

/// Клавиша панели. Клавиша открытого раздела остаётся нажатой и горит его
/// цветом.
class NavigationItemButton extends StatelessWidget {
  const NavigationItemButton({
    required this.item,
    required this.selected,
    required this.inline,
    required this.fontSize,
    required this.onTap,
    super.key,
  });

  final NavBarItem item;
  final bool selected;
  final bool inline;
  final double fontSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (:face, ink: color) = item.section.keyColors(context, lit: selected);
    final style = theme.navigationBarTheme.labelTextStyle
            ?.resolve({if (selected) WidgetState.selected}) ??
        theme.textTheme.labelSmall!;
    // Выбранный значок чуть подрастает: видно не только цветом.
    final icon = AnimatedScale(
      scale: selected ? 1.12 : 1,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      curve: Curves.easeOutBack,
      child: Icon(selected ? item.selectedIcon : item.icon,
          size: 22, color: color),
    );
    final label = Text(
      item.label,
      maxLines: 1,
      textScaler: TextScaler.noScaling,
      style: style.copyWith(fontSize: fontSize, height: 1.2, color: color),
    );
    return Semantics(
      selected: selected,
      child: Tooltip(
        message: item.label,
        excludeFromSemantics: true,
        child: Padding(
          padding: NavBarMetrics.keyGap,
          child: KeycapButton(
            face: face,
            held: selected,
            keyboard: true,
            feel: PressFeel.latch,
            onTap: onTap,
            child: Padding(
              // Бортик спереди крышки не место для подписи.
              padding: const EdgeInsets.only(bottom: Keycap.depth),
              child: inline
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [icon, const SizedBox(width: 8), label],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [icon, const SizedBox(height: 1), label],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
