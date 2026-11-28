import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'shopping_bound_field.dart';

/// Графа количества у строки закупки: «2», «10 шт», «1,5 кг».
///
/// Сохраняется сразу при вводе, как и цена: чтобы указать количество у товара
/// из заготовок или поправить его в магазине, не нужно искать скрытое меню.
class ShoppingQuantityField extends StatelessWidget {
  const ShoppingQuantityField({
    super.key,
    required this.item,
    required this.onChanged,
  });

  final ShoppingItem item;
  final ValueChanged<ShoppingItem Function(ShoppingItem)> onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return ShoppingBoundField(
      key: ValueKey('shopping_quantity_${item.id}'),
      label: strings.shoppingQuantity,
      value: item.quantity,
      style: Theme.of(context).textTheme.bodyMedium,
      hintText: '1',
      validate: item.unitPrice == null
          ? null
          : (text) => shoppingQuantityAmount(text) == null
              ? strings.shoppingQuantityInvalid
              : null,
      onChanged: (text) => onChanged((current) {
        if (current.unitPrice != null && shoppingQuantityAmount(text) == null) {
          return current;
        }
        return current.copyWith(quantity: text);
      }),
    );
  }
}
