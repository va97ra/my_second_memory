import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/field_clear_button.dart';
import 'shopping_field_line.dart';

/// Верх полки: поиск по всему каталогу и кнопка для товара, которого там нет.
class ShoppingShelfHeader extends StatelessWidget {
  const ShoppingShelfHeader({
    super.key,
    required this.search,
    required this.onSearch,
    required this.onNew,
  });

  final TextEditingController search;
  final VoidCallback onSearch;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Не помещаются рядом — кнопка уходит на свою строку: заголовок
          // не ужимают.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                strings.shoppingGoodsTitle,
                style: theme.textTheme.titleLarge,
              ),
              OutlinedButton.icon(
                key: const ValueKey('shopping_new'),
                onPressed: onNew,
                icon: const Icon(Icons.add_rounded),
                label: Text(strings.shoppingNewGood),
              ),
            ],
          ),
          TextField(
            key: const ValueKey('shopping_search'),
            controller: search,
            onChanged: (_) => onSearch(),
            textInputAction: TextInputAction.search,
            decoration: shoppingFieldLine(context).copyWith(
              hintText: strings.shoppingFindGood,
              prefixIcon: const Icon(Icons.search_rounded, size: 22),
              suffixIcon: search.text.isEmpty
                  ? null
                  : FieldClearButton(
                      tooltip: strings.clearSearch,
                      onPressed: () {
                        search.clear();
                        onSearch();
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
