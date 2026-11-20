import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import 'shopping_catalog_section.dart';
import 'shopping_catalog_sections.dart';
import 'shopping_manual_entry.dart';

/// Полоска «Добавить…»: нажатие раскрывает под ней окно добавления.
///
/// Сверху строка, чтобы вписать своё, с плюсом справа; ниже разделы
/// заготовок — каждый свёрнут и раскрывается своим списком с галочками.
/// Закрытое окно — одна строка (решение владельца 20 ноября 2026).
class ShoppingAddPanel extends StatefulWidget {
  const ShoppingAddPanel({
    super.key,
    required this.sections,
    required this.isChecked,
    required this.onToggle,
    required this.suggest,
    required this.onAdd,
    required this.onRemoveTemplate,
  });

  final List<ShoppingSection> sections;
  final bool Function(String name) isChecked;

  /// Галочка у заготовки; [section] — раздел, в котором её отметили.
  final void Function(String name, bool checked, String section) onToggle;
  final List<String> Function(String query) suggest;
  final void Function(String text, String? section) onAdd;
  final ValueChanged<String> onRemoveTemplate;

  @override
  State<ShoppingAddPanel> createState() => _ShoppingAddPanelState();
}

class _ShoppingAddPanelState extends State<ShoppingAddPanel> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NotebookPressable(
            key: const ValueKey('shopping_add_strip'),
            onTap: () => setState(() => _open = !_open),
            borderRadius: BorderRadius.zero,
            child: SizedBox(
              height: 52,
              child: Row(
                children: [
                  const SizedBox(width: 14),
                  Icon(Icons.add_rounded, color: colors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      strings.shoppingAddHint,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child:
                        Icon(Icons.expand_more_rounded, color: colors.primary),
                  ),
                  const SizedBox(width: 12),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !_open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ShoppingManualEntry(
                          sections: [
                            for (final section in widget.sections)
                              if (section.id != shoppingFrequentSectionId)
                                (id: section.id, title: section.title),
                          ],
                          suggest: widget.suggest,
                          onAdd: widget.onAdd,
                        ),
                        for (final section in widget.sections)
                          if (section.items.isNotEmpty)
                            ShoppingCatalogSection(
                              key: ValueKey(section.title),
                              title: section.title,
                              items: section.items,
                              isChecked: widget.isChecked,
                              onToggle: (name, checked) =>
                                  widget.onToggle(name, checked, section.id),
                              onRemove: widget.onRemoveTemplate,
                            ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
