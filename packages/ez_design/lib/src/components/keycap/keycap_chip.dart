import 'package:flutter/material.dart';

import '../../themes/app_section.dart';
import 'keycap_button.dart';

/// Клавиша по размеру подписи, для рядов, которые листают вбок: отделы,
/// теги, закупки дня. Открытая остаётся нажатой.
class KeycapChip extends StatelessWidget {
  const KeycapChip({
    required this.label,
    required this.onTap,
    this.detail,
    this.icon,
    this.held = false,
    super.key,
  });

  final String label;

  /// Число или уточнение рядом с подписью, тише её.
  final String? detail;
  final Widget? icon;
  final bool held;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (:face, :ink) =
        SectionScope.of(context).keyColors(context, lit: held);
    return Semantics(
      selected: held,
      child: KeycapButton(
        face: face,
        held: held,
        keyboard: true,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Center(
              widthFactor: 1,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  if (icon case final icon?) icon,
                  Flexible(
                    child: Text.rich(
                      TextSpan(
                        text: label,
                        children: [
                          if (detail case final detail?)
                            TextSpan(
                              text: '  $detail',
                              style: TextStyle(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w700, color: ink),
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
}
