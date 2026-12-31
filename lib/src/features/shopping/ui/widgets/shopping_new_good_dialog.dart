import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'shopping_catalog_sections.dart';
import 'shopping_field_line.dart';
import 'shopping_section_picker.dart';

/// Вписанное руками и отдел, где оно теперь будет стоять.
typedef ShoppingNewGood = ({List<ShoppingInputLine> lines, String section});

/// Товар, которого нет в каталоге: название, сколько и в какой отдел. Нужного
/// отдела нет — его заводят здесь же, вписав название.
///
/// Несколько названий через запятую — несколько товаров.
class ShoppingNewGoodDialog extends StatefulWidget {
  const ShoppingNewGoodDialog({
    super.key,
    required this.name,
    required this.sections,
    required this.section,
  });

  /// С чего начать: то, что искали на полке и не нашли.
  final String name;
  final List<ShoppingSection> sections;
  final String section;

  @override
  State<ShoppingNewGoodDialog> createState() => _ShoppingNewGoodDialogState();
}

class _ShoppingNewGoodDialogState extends State<ShoppingNewGoodDialog> {
  late final _name = TextEditingController(text: widget.name);
  final _quantity = TextEditingController();
  late final _section =
      ShoppingSectionChoice(sections: widget.sections, id: widget.section);

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    _section.dispose();
    super.dispose();
  }

  void _add() {
    final lines = parseShoppingInput(_name.text);
    final section = _section.id;
    if (lines.isEmpty || section == null) return;
    final quantity = _quantity.text.trim();
    Navigator.pop<ShoppingNewGood>(context, (
      lines: lines.length == 1 && quantity.isNotEmpty
          ? [ShoppingInputLine(name: lines.single.name, quantity: quantity)]
          : lines,
      section: section,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final line = shoppingFieldLine(context);
    return AlertDialog(
      scrollable: true,
      title: Text(strings.shoppingNewGood),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const ValueKey('shopping_new_name'),
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: line.copyWith(labelText: strings.shoppingItemName),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('shopping_new_quantity'),
              controller: _quantity,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _add(),
              decoration: line.copyWith(
                labelText: strings.shoppingQuantity,
                hintText: '1',
              ),
            ),
            const SizedBox(height: 12),
            ShoppingSectionPicker(choice: _section, onDone: _add),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.cancel),
        ),
        FilledButton(
          key: const ValueKey('shopping_new_add'),
          onPressed: _add,
          child: Text(strings.shoppingAddItems),
        ),
      ],
    );
  }
}
