import 'package:flutter/material.dart';

/// Подпись раздела страницы прямо на коже: «Впереди», «Лимиты», «Календарь».
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {this.trailing, super.key});

  final String text;

  /// Кнопка раздела у правого края.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = Text(
      text,
      style: theme.textTheme.titleSmall?.copyWith(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.86),
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
      ),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(4, trailing == null ? 14 : 2, 0, 8),
      child: trailing == null
          ? label
          : Row(children: [Expanded(child: label), trailing!]),
    );
  }
}
