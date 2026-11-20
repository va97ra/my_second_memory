import 'package:flutter/material.dart';

/// Подпись раздела вкладки и карточки закупки: «Впереди», «Часто берёшь».
class ShoppingSectionLabel extends StatelessWidget {
  const ShoppingSectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.onSurface,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
