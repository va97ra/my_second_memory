import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

/// Низ карточки закупки: сколько куплено и сколько осталось, а у
/// подтверждённой — на какую сумму.
class ShoppingCardFooter extends StatelessWidget {
  const ShoppingCardFooter({
    required this.list,
    required this.accent,
    super.key,
  });

  final ShoppingList list;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final strong = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurface,
      fontWeight: FontWeight.w800,
    );
    if (list.isConfirmed) {
      return Text(
        strings.shoppingTotalLabel(
          strings.money(list.spent.toString(), list.spentCurrencyCode ?? ''),
        ),
        key: const ValueKey('shopping_confirmed_card_total'),
        textAlign: TextAlign.end,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: strong,
      );
    }
    final total = list.items.length;
    final bought = list.boughtItems.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(strings.shoppingProgress(bought, total), style: strong),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                bought == total && total > 0
                    ? strings.shoppingAllBought
                    : strings.shoppingLeft(total - bought),
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ShareBar(
          share: total == 0 ? 0 : bought / total,
          color: accent,
          height: 6,
        ),
      ],
    );
  }
}
