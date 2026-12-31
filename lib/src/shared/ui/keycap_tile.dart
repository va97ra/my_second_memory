import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Клавиша со значком, подписью и тем, что сейчас выбрано. Включённая остаётся
/// нажатой и горит.
class KeycapTile extends StatelessWidget {
  const KeycapTile({
    required this.label,
    required this.onTap,
    this.icon,
    this.value,
    this.held = false,
    this.feel = PressFeel.key,
    super.key,
  });

  final String label;
  final IconData? icon;
  final String? value;
  final bool held;
  final PressFeel feel;

  /// `null` — клавиша погашена.
  final VoidCallback? onTap;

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
        feel: feel,
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? 0.45 : 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 9, 8, 8 + Keycap.depth),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 2,
                children: [
                  if (icon case final icon?) Icon(icon, size: 22, color: ink),
                  _label(
                    theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      color: ink,
                    ),
                  ),
                  if (value case final value?)
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: held ? ink : theme.colorScheme.onSurfaceVariant,
                        height: 1.2,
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

  /// Подпись переносится между словами, а одно слово сжимается: разорвать его
  /// посередине хуже, чем написать чуть мельче.
  Widget _label(TextStyle? style) {
    if (label.contains(' ')) {
      return Text(
        label,
        maxLines: 2,
        textAlign: TextAlign.center,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(label, maxLines: 1, style: style),
    );
  }
}
