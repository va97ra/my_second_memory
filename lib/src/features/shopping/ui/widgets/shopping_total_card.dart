import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

/// Итог закупки отдельной карточкой под списком: сколько потрачено и
/// сколько из списка уже куплено.
class ShoppingTotalCard extends StatelessWidget {
  const ShoppingTotalCard({
    super.key,
    required this.list,
    required this.currencyCode,
  });

  final ShoppingList list;

  /// Валюта цен: у подтверждённой закупки — её собственная.
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(top: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.shoppingTotal,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    list.isConfirmed
                        ? strings.shoppingConfirmedNote
                        : strings.shoppingBoughtOf(
                            list.boughtItems.length,
                            list.items.length,
                          ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              formatMoneyWithMark(
                list.total.toString(),
                list.currencyCode ?? currencyCode,
              ),
              key: const ValueKey('shopping_total'),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
