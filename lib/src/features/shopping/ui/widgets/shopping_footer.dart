import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

/// Низ закупки: итог и «Подтвердить покупку», а у подтверждённой — пометка
/// и возврат в работу.
class ShoppingFooter extends StatelessWidget {
  const ShoppingFooter({
    super.key,
    required this.list,
    required this.currencyCode,
    required this.onConfirm,
    required this.onReopen,
  });

  final ShoppingList list;

  /// Валюта, в которой уйдёт расход: у подтверждённой — её собственная.
  final String currencyCode;
  final VoidCallback onConfirm;
  final VoidCallback onReopen;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.shoppingTotal,
                        style: theme.textTheme.titleSmall?.copyWith(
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
                        style: muted,
                      ),
                    ],
                  ),
                ),
                Text(
                  '${list.total} ${list.currencyCode ?? currencyCode}',
                  key: const ValueKey('shopping_total'),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 48,
            child: list.isConfirmed
                ? OutlinedButton.icon(
                    key: const ValueKey('shopping_reopen'),
                    onPressed: onReopen,
                    icon: const Icon(Icons.undo_rounded),
                    label: Text(strings.shoppingReopen),
                  )
                : FilledButton.icon(
                    key: const ValueKey('shopping_confirm'),
                    onPressed: canConfirmShopping(list) ? onConfirm : null,
                    icon: const Icon(Icons.check_rounded),
                    label: Text(strings.shoppingConfirm),
                  ),
          ),
        ],
      ),
    );
  }
}
