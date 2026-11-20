import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

/// Ответ правки строки: новая строка или «убрать из списка».
typedef ShoppingItemEdit = ({ShoppingItem? item, bool remove});

/// Правка строки закупки: название и количество.
class ShoppingItemDialog extends StatefulWidget {
  const ShoppingItemDialog({super.key, required this.item});

  final ShoppingItem item;

  @override
  State<ShoppingItemDialog> createState() => _ShoppingItemDialogState();
}

class _ShoppingItemDialogState extends State<ShoppingItemDialog> {
  late final _name = TextEditingController(text: widget.item.name);
  late final _quantity = TextEditingController(text: widget.item.quantity);

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return AlertDialog(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const ValueKey('shopping_item_name'),
            controller: _name,
            autofocus: true,
            decoration: InputDecoration(labelText: strings.shoppingItemName),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('shopping_item_quantity'),
            controller: _quantity,
            decoration: InputDecoration(labelText: strings.shoppingQuantity),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop<ShoppingItemEdit>(
            context,
            (item: null, remove: true),
          ),
          child: Text(strings.shoppingRemoveItem),
        ),
        FilledButton(
          onPressed: () {
            if (_name.text.trim().isEmpty) return;
            Navigator.pop<ShoppingItemEdit>(context, (
              item: widget.item.copyWith(
                name: _name.text,
                quantity: _quantity.text,
              ),
              remove: false,
            ));
          },
          child: Text(strings.save),
        ),
      ],
    );
  }
}
