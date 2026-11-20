import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'shopping_bound_field.dart';

/// Графа цены у строки закупки. Пустая, пока не купили; вписанная цена
/// заодно отмечает товар купленным — в магазине это одно движение, а не два.
class ShoppingPriceField extends StatelessWidget {
  const ShoppingPriceField({
    super.key,
    required this.item,
    required this.currencyMark,
    required this.onChanged,
  });

  static const width = 92.0;

  final ShoppingItem item;

  /// Знак валюты после вписанной цены: «89 ₽».
  final String currencyMark;
  final ValueChanged<ShoppingItem> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final filled = item.price != null;
    return SizedBox(
      width: width,
      child: ShoppingBoundField(
        key: ValueKey('shopping_price_${item.id}'),
        value: item.price ?? '',
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textAlign: TextAlign.end,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
        decoration: InputDecoration(
          isDense: true,
          hintText: AppStrings.of(context).shoppingPrice,
          suffixText: filled ? currencyMark : null,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(
              color: filled ? colors.primary : colors.outlineVariant,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: colors.primary, width: 2),
          ),
        ),
        onChanged: (text) {
          if (text.trim().isEmpty) {
            onChanged(item.copyWith(clearPrice: true));
            return;
          }
          // Недописанное («12,») не сохраняется: дождёмся следующей цифры.
          final price = tryNormalizedMoneyAmount(text);
          if (price == null) return;
          onChanged(item.copyWith(price: price, bought: true));
        },
      ),
    );
  }
}
