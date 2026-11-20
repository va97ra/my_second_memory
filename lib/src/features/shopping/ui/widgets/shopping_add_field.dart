import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';

import 'shopping_suggestion_row.dart';

/// Поле «Добавить…» с подсказками из каталога.
///
/// Enter добавляет набранное и оставляет клавиатуру открытой: следующую
/// строку пишут сразу. Под полем, пока набирают, — подходящие названия; нажатие
/// на любое добавляет его.
class ShoppingAddField extends StatefulWidget {
  const ShoppingAddField({
    super.key,
    required this.suggest,
    required this.onAdd,
  });

  /// Подходящие названия для набранного.
  final List<String> Function(String query) suggest;

  /// Набранное целиком: строку разбирает тот, кто добавляет.
  final ValueChanged<String> onAdd;

  @override
  State<ShoppingAddField> createState() => _ShoppingAddFieldState();
}

class _ShoppingAddFieldState extends State<ShoppingAddField> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _add(String text) {
    if (text.trim().isEmpty) return;
    widget.onAdd(text);
    _controller.clear();
    setState(() {});
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    final query = _controller.text;
    final suggestions = widget.suggest(query);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('shopping_add_field'),
          controller: _controller,
          focusNode: _focus,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: _add,
          // Своя обработка Enter: без неё поле теряло бы фокус, и клавиатура
          // пряталась после каждой строки.
          onEditingComplete: () {},
          decoration: InputDecoration(
            isDense: true,
            prefixIcon: const Icon(Icons.add_rounded),
            hintText: strings.shoppingAddHint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        for (final name in suggestions)
          ShoppingSuggestionRow(
            key: ValueKey('shopping_suggestion_$name'),
            icon: Icons.history_rounded,
            text: name,
            color: colors.primary,
            onTap: () => _add(name),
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
