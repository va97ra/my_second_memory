import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'shopping_catalog_products.dart';
import 'shopping_catalog_sections.dart';
import 'shopping_manual_entry.dart';
import 'shopping_plan_button.dart';

/// Кнопка в карточке закупки и каталог, раскрывающийся под ней.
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
  final void Function(String name, bool checked, String section) onToggle;
  final List<String> Function(String query) suggest;
  final void Function(String text, String? section, String quantity) onAdd;
  final ValueChanged<String> onRemoveTemplate;

  @override
  State<ShoppingAddPanel> createState() => _ShoppingAddPanelState();
}

class _ShoppingAddPanelState extends State<ShoppingAddPanel> {
  final _buttonFocus = FocusNode();
  bool _open = false;
  String? _sectionId;

  @override
  void dispose() {
    _buttonFocus.dispose();
    super.dispose();
  }

  void _closeWithKeyboard() {
    setState(() => _open = false);
    _buttonFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;

    return CallbackShortcuts(
      bindings: {
        if (_open)
          const SingleActivator(LogicalKeyboardKey.escape): _closeWithKeyboard,
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            expanded: _open,
            child: OutlinedButton(
              key: const ValueKey('shopping_add_strip'),
              focusNode: _buttonFocus,
              onPressed: () => setState(() => _open = !_open),
              style: OutlinedButton.styleFrom(
                backgroundColor: Color.alphaBlend(
                  colors.primary.withValues(alpha: 0.10),
                  colors.surface,
                ),
                side: BorderSide(color: colors.primary.withValues(alpha: 0.28)),
                elevation: 0,
                minimumSize: const Size(0, 48),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              child: Row(
                children: [
                  Icon(Icons.add_rounded, color: colors.primary),
                  const SizedBox(width: 12),
                  Expanded(child: Text(strings.shoppingAddItems)),
                  Icon(
                    _open
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: colors.primary,
                  ),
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
                : _catalog(context),
          ),
        ],
      ),
    );
  }

  Widget _catalog(BuildContext context) {
    final sections = [
      for (final section in widget.sections)
        if (section.id != shoppingFrequentSectionId || section.items.isNotEmpty)
          section,
    ];
    final current = sections.firstWhere(
      (section) => section.id == _sectionId,
      orElse: () => sections
          .firstWhere((section) => section.id != shoppingFrequentSectionId),
    );
    return Padding(
      key: const ValueKey('shopping_catalog_inline'),
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ShoppingPlanButton<String>(
            key: const ValueKey('shopping_manual_section'),
            icon: Icons.folder_outlined,
            label: current.title,
            options: [
              for (final section in sections) (section.id, section.title)
            ],
            onSelected: (id) => setState(() => _sectionId = id),
          ),
          const SizedBox(height: 8),
          ShoppingManualEntry(
            section: current.id == shoppingFrequentSectionId
                ? sections.last.id
                : current.id,
            suggest: widget.suggest,
            onAdd: widget.onAdd,
          ),
          ShoppingCatalogProducts(
            items: current.items,
            isChecked: widget.isChecked,
            onToggle: (name, checked) =>
                widget.onToggle(name, checked, current.id),
            onRemove: widget.onRemoveTemplate,
          ),
        ],
      ),
    );
  }
}
