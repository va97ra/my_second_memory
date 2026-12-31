import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/chrome/main_page_header.dart';
import '../../../../shared/ui/record_search_field.dart';

/// Шапка финансов при открытой лупе. Стрелок месяца здесь нет: найденное
/// собрано со всех месяцев сразу.
class FinanceSearchHeader extends StatelessWidget {
  const FinanceSearchHeader({
    super.key,
    required this.query,
    required this.onSearch,
    required this.onClose,
  });

  final String query;
  final ValueChanged<String> onSearch;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return MainPageHeader(
      rowKey: const ValueKey('finance_header_card'),
      hint: strings.financeSearchPageHint,
      center: RecordSearchField(
        query: query,
        hint: strings.financeSearchHint,
        onChanged: onSearch,
      ),
      actions: [
        IconButton(
          key: const ValueKey('finance_search'),
          tooltip: strings.closeSearch,
          onPressed: onClose,
          icon: const Icon(Icons.close_rounded, size: 22),
          style: notebookIconButtonStyle(),
        ),
      ],
    );
  }
}
