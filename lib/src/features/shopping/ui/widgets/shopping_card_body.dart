import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../shopping_plan_text.dart';
import 'shopping_card_footer.dart';

/// Что написано на карточке закупки: название, товары и сколько куплено.
class ShoppingCardBody extends StatelessWidget {
  const ShoppingCardBody({
    required this.list,
    required this.accent,
    super.key,
  });

  final ShoppingList list;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          shoppingTitle(AppStrings.of(context), list),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: list.isConfirmed
                ? theme.colorScheme.onSurfaceVariant
                : theme.colorScheme.onSurface,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: Text(
            [for (final item in list.items) item.name].join(', '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        ShoppingCardFooter(list: list, accent: accent),
      ],
    );
  }
}
