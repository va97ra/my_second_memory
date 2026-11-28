import 'package:flutter/material.dart';

/// Товары выбранного раздела. Долгое нажатие убирает заготовку из каталога.
class ShoppingCatalogProducts extends StatelessWidget {
  const ShoppingCatalogProducts({
    super.key,
    required this.items,
    required this.isChecked,
    required this.onToggle,
    required this.onRemove,
  });

  final List<String> items;
  final bool Function(String name) isChecked;
  final void Function(String name, bool checked) onToggle;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final name in items)
          GestureDetector(
            onLongPress: () => onRemove(name),
            child: CheckboxListTile(
              key: ValueKey('shopping_chip_$name'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(name),
              value: isChecked(name),
              onChanged: (checked) => onToggle(name, checked ?? false),
            ),
          ),
      ],
    );
  }
}
