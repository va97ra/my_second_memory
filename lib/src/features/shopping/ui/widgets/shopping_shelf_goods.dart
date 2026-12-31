import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/shopping_lists_controller.dart';
import '../../state/shopping_picks_controller.dart';
import 'shopping_shelf_row.dart';

/// Товары на полке: у каждого «+», у выбранного — сколько его взять.
class ShoppingShelfGoods extends ConsumerWidget {
  const ShoppingShelfGoods({
    super.key,
    required this.listId,
    required this.goods,
    required this.query,
    required this.onNew,
    required this.onRemoveTemplate,
  });

  final String listId;
  final List<String> goods;

  /// Что ищут. Если такого товара нет, его предлагают вписать.
  final String query;
  final VoidCallback onNew;
  final ValueChanged<String> onRemoveTemplate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wanted = shoppingNameKey(query);
    final known = goods.any((name) => shoppingNameKey(name) == wanted);
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        for (final name in goods) _row(ref, name),
        if (query.isNotEmpty && !known)
          Padding(
            padding: const EdgeInsets.all(12),
            child: OutlinedButton.icon(
              key: const ValueKey('shopping_new_named'),
              onPressed: onNew,
              icon: const Icon(Icons.add_rounded),
              label: Text(AppStrings.of(context).shoppingAddNamed(query)),
            ),
          ),
      ],
    );
  }

  Widget _row(WidgetRef ref, String name) {
    final key = shoppingNameKey(name);
    final picks = shoppingPicksProvider(listId);
    final controller = ref.read(picks.notifier);
    final waiting = ref
        .watch(shoppingListByIdProvider(listId))
        ?.items
        .where((item) => !item.bought && shoppingNameKey(item.name) == key)
        .firstOrNull;
    return ShoppingShelfRow(
      key: ValueKey('shopping_good_$name'),
      name: name,
      quantity: ref
          .watch(picks)
          .where((pick) => shoppingNameKey(pick.name) == key)
          .firstOrNull
          ?.quantity,
      inBasket: waiting == null
          ? null
          : shoppingQuantityLabel(
              waiting.quantity.isEmpty ? '1' : waiting.quantity,
            ),
      onMore: () => controller.more(name),
      onLess: () => controller.less(name),
      onRemove: () => onRemoveTemplate(name),
    );
  }
}
