import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import 'shopping_catalog_sections.dart';

/// Ряд отделов над полкой. Клавиша открытого отдела остаётся нажатой.
class ShoppingShelfSections extends StatelessWidget {
  const ShoppingShelfSections({
    super.key,
    required this.sections,
    required this.current,
    required this.onChanged,
  });

  final List<ShoppingSection> sections;
  final String current;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: Row(
          children: [
            for (final (index, section) in sections.indexed) ...[
              if (index > 0) const SizedBox(width: 6),
              KeycapChip(
                key: ValueKey('shopping_section_${section.id}'),
                label: section.title,
                held: section.id == current,
                onTap: () => onChanged(section.id),
              ),
            ],
          ],
        ),
      );
}
