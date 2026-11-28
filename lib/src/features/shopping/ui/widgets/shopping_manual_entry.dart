import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import 'shopping_suggestion_row.dart';

/// Строка, чтобы вписать своё, с количеством, плюсом и подсказками.
///
/// Enter или плюс добавляют набранное и оставляют клавиатуру открытой:
/// следующую строку пишут сразу. Под строкой, пока набирают, — подходящие
/// названия; нажатие на любое добавляет его.
class ShoppingManualEntry extends StatefulWidget {
  const ShoppingManualEntry({
    super.key,
    required this.section,
    required this.suggest,
    required this.onAdd,
  });

  /// Раздел, к которому относится вписанный вручную товар.
  final String section;

  /// Подходящие названия для набранного.
  final List<String> Function(String query) suggest;

  /// Набранное целиком, раздел и количество; `null` у раздела — подсказка
  /// из прошлых закупок, у неё раздел уже свой.
  final void Function(String text, String? section, String quantity) onAdd;

  @override
  State<ShoppingManualEntry> createState() => _ShoppingManualEntryState();
}

class _ShoppingManualEntryState extends State<ShoppingManualEntry> {
  final _controller = TextEditingController();
  final _quantityController = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _quantityController.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _add(String text, {bool fromHistory = false}) {
    if (text.trim().isEmpty) return;
    widget.onAdd(
      text,
      fromHistory ? null : widget.section,
      _quantityController.text,
    );
    _controller.clear();
    _quantityController.clear();
    setState(() {});
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    final query = _controller.text;
    final suggestions = widget.suggest(query);
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(8));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('shopping_add_field'),
                controller: _controller,
                focusNode: _focus,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                onSubmitted: _add,
                // Без этого Enter снимает фокус и прячет клавиатуру.
                onEditingComplete: () {},
                decoration: InputDecoration(
                  isDense: true,
                  hintText: strings.shoppingManualHint,
                  border: border,
                ),
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 82,
              child: TextField(
                key: const ValueKey('shopping_add_quantity_field'),
                controller: _quantityController,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _add(_controller.text),
                onEditingComplete: () {},
                decoration: InputDecoration(
                  isDense: true,
                  hintText: strings.shoppingQuantityHint,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  border: border,
                ),
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              key: const ValueKey('shopping_manual_add'),
              tooltip: strings.shoppingAddHint,
              onPressed: () => _add(_controller.text),
              icon: Icon(Icons.add_rounded, color: colors.primary),
              style: notebookIconButtonStyle(),
            ),
          ],
        ),
        for (final name in suggestions)
          ShoppingSuggestionRow(
            key: ValueKey('shopping_suggestion_$name'),
            icon: Icons.history_rounded,
            text: name,
            color: colors.primary,
            onTap: () => _add(name, fromHistory: true),
          ),
        if (query.trim().isNotEmpty)
          ShoppingSuggestionRow(
            icon: Icons.add_rounded,
            text: strings.shoppingAddNamed(query.trim()),
            color: colors.primary,
            onTap: () => _add(query),
          ),
      ],
    );
  }
}
