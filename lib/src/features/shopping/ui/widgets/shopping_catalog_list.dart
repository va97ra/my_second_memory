import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';

import 'shopping_catalog_section.dart';

/// Каталог под списком закупки: разделы рамками, каждый раскрывается своим
/// списком. «Часто берёшь» открыт сразу — оттуда берут чаще всего.
class ShoppingCatalogList extends StatelessWidget {
  const ShoppingCatalogList({
    super.key,
    required this.sections,
    required this.onPick,
  });

  /// Разделы с названиями; то, что уже в закупке, сюда не попадает.
  final List<({String title, List<String> items})> sections;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 6),
        for (final (index, section) in sections.indexed)
          if (section.items.isNotEmpty)
            ShoppingCatalogSection(
              key: ValueKey(section.title),
              title: section.title,
              items: section.items,
              onPick: onPick,
              initiallyOpen: index == 0,
            ),
      ],
    );
  }
}

/// Разделы каталога для закупки: сначала частое, потом стартовый набор.
List<({String title, List<String> items})> shoppingCatalogSections(
  AppStrings strings, {
  required List<String> frequent,
  required bool Function(String name) inList,
}) =>
    [
      (title: strings.shoppingFrequent, items: frequent),
      for (final section in strings.shoppingStarterCatalog)
        (
          title: section.title,
          items: [
            for (final name in section.items)
              if (!inList(name) && !frequent.contains(name)) name,
          ],
        ),
    ];
