import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'shopping_item_fields.dart';

/// Ответ правки строки: новая строка или «убрать из списка».
typedef ShoppingItemEdit = ({ShoppingItem? item, bool remove});

/// Правка названия, количества и цены товара.
class ShoppingItemDialog extends StatefulWidget {
  const ShoppingItemDialog({
    super.key,
    required this.item,
    required this.currencyCode,
  });

  final ShoppingItem item;
  final String currencyCode;

  @override
  State<ShoppingItemDialog> createState() => _ShoppingItemDialogState();
}

class _ShoppingItemDialogState extends State<ShoppingItemDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.item.name);
  late ShoppingItem _draft = widget.item;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return AlertDialog(
      scrollable: true,
      content: SizedBox(
        width: 360,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const ValueKey('shopping_item_name'),
                controller: _name,
                autofocus: true,
                decoration:
                    InputDecoration(labelText: strings.shoppingItemName),
              ),
              const SizedBox(height: 12),
              ShoppingItemFields(
                item: _draft,
                currencyCode: widget.currencyCode,
                showLegacyAmountAction: true,
                onChanged: (update) => setState(() => _draft = update(_draft)),
              ),
            ],
          ),
        ),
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
            if (_name.text.trim().isEmpty || !_form.currentState!.validate()) {
              return;
            }
            Navigator.pop<ShoppingItemEdit>(context, (
              item: _draft.copyWith(name: _name.text),
              remove: false,
            ));
          },
          child: Text(strings.save),
        ),
      ],
    );
  }
}
