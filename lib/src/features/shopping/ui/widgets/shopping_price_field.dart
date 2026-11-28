import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'shopping_bound_field.dart';

/// Цена за единицу. Пустая, пока не купили; вписанная цена
/// заодно отмечает товар купленным — в магазине это одно движение, а не два.
class ShoppingPriceField extends StatelessWidget {
  const ShoppingPriceField({
    super.key,
    required this.item,
    required this.currencyMark,
    required this.onChanged,
  });

  final ShoppingItem item;

  /// Знак валюты после вписанной цены: «89 ₽».
  final String currencyMark;
  final ValueChanged<ShoppingItem Function(ShoppingItem)> onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return ShoppingBoundField(
      key: ValueKey('shopping_price_${item.id}'),
      label: strings.shoppingUnitPrice,
      value: item.unitPrice ?? '',
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: Theme.of(context).textTheme.bodyMedium,
      hintText: '—',
      suffixText: item.unitPrice == null ? null : currencyMark,
      validate: (text) {
        if (text.trim().isEmpty) return null;
        if (shoppingQuantityAmount(item.quantity) == null) {
          return strings.shoppingQuantityInvalid;
        }
        return tryNormalizedMoneyAmount(text) == null
            ? strings.shoppingUnitPriceInvalid
            : null;
      },
      onChanged: (text) {
        if (text.trim().isEmpty) {
          onChanged((current) => current.copyWith(clearPrice: true));
          return;
        }
        // Недописанное («12,») не сохраняется: дождёмся следующей цифры.
        final price = tryNormalizedMoneyAmount(text);
        if (price == null) return;
        onChanged((current) => shoppingQuantityAmount(current.quantity) == null
            ? current
            : current.copyWith(unitPrice: price, bought: true));
      },
    );
  }
}
