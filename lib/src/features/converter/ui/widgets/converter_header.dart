import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/keycap_picker_sheet.dart';
import '../../../../shared/ui/page_hint_row.dart';
import 'converter_helpers.dart';

/// Над табло: какую величину переводят и сохранённые расчёты.
class ConverterHeader extends StatelessWidget {
  const ConverterHeader({
    required this.category,
    required this.onCategory,
    required this.onSaved,
    super.key,
  });

  final UnitCategory category;
  final ValueChanged<UnitCategory> onCategory;
  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return SizedBox(
      height: notebookIconButtonSize,
      child: PageHintRow(
        hint: strings.converterPageHint,
        child: Row(
          spacing: 8,
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const ValueKey('converter_category'),
                onPressed: () => _pick(context, strings),
                icon: Icon(categoryIcon(category)),
                label: Text(
                  categoryLabel(category, strings),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            IconButton(
              key: const ValueKey('converter_saved'),
              tooltip: strings.savedCalculations,
              onPressed: onSaved,
              icon: const Icon(Icons.bookmarks_outlined),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pick(BuildContext context, AppStrings strings) async {
    final picked = await showKeycapPicker(
      context,
      title: strings.category,
      selected: category,
      options: [
        for (final item in UnitCategory.values)
          KeycapOption(
            item,
            categoryLabel(item, strings),
            icon: categoryIcon(item),
          ),
      ],
    );
    if (picked != null) onCategory(picked);
  }
}
