import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import 'shopping_plan_button.dart';
import 'shopping_suggestion_row.dart';

/// Строка, чтобы вписать своё, с плюсом справа и подсказками из каталога.
///
/// Enter или плюс добавляют набранное и оставляют клавиатуру открытой:
/// следующую строку пишут сразу. Под строкой, пока набирают, — подходящие
/// названия; нажатие на любое добавляет его.
///
/// Над строкой — выбор раздела: вписанное встанет в нём среди заготовок и в
/// следующий раз отмечается галочкой, а не пишется заново.
class ShoppingManualEntry extends StatefulWidget {
  const ShoppingManualEntry({
    super.key,
    required this.sections,
    required this.suggest,
    required this.onAdd,
  });

  /// Разделы, к которым можно отнести своё. Последний — «Другое»: он же
  /// выбран, пока человек ничего не выбрал.
  final List<({String id, String title})> sections;

  /// Подходящие названия для набранного.
  final List<String> Function(String query) suggest;

  /// Набранное целиком и раздел; `null` у раздела — подсказка из прошлых
  /// закупок, у неё раздел уже свой. Строку разбирает тот, кто добавляет.
  final void Function(String text, String? section) onAdd;

  @override
  State<ShoppingManualEntry> createState() => _ShoppingManualEntryState();
}

class _ShoppingManualEntryState extends State<ShoppingManualEntry> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  late String _section = widget.sections.last.id;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _add(String text, {bool fromHistory = false}) {
    if (text.trim().isEmpty) return;
    widget.onAdd(text, fromHistory ? null : _section);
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

    final chosen = widget.sections.firstWhere((s) => s.id == _section);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ShoppingPlanButton<String>(
          key: const ValueKey('shopping_manual_section'),
          icon: Icons.category_rounded,
          label: '${strings.shoppingPickSection}: ${chosen.title}',
          options: [
            for (final section in widget.sections) (section.id, section.title),
          ],
          onSelected: (id) => setState(() => _section = id),
        ),
        const SizedBox(height: 6),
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
            hintText: strings.shoppingManualHint,
            suffixIcon: IconButton(
              key: const ValueKey('shopping_manual_add'),
              tooltip: strings.shoppingAddHint,
              onPressed: () => _add(_controller.text),
              icon: Icon(Icons.add_rounded, color: colors.primary),
              style: notebookIconButtonStyle(),
            ),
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
