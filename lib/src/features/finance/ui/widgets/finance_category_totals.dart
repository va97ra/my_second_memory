import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/disclosure_row.dart';
import 'finance_category_bar.dart';
import 'finance_category_colors.dart';
import 'finance_name_amount.dart';
import 'ledger_rules.dart';

/// Расходы по категориям: общая полоса, а строки книги под ней раскрываются
/// нажатием. Свёрнутые не отнимают места у самих записей.
class FinanceCategoryTotals extends StatefulWidget {
  const FinanceCategoryTotals({
    required this.categories,
    required this.currencyCode,
    super.key,
  });

  final List<FinanceCategoryTotal> categories;
  final String currencyCode;

  @override
  State<FinanceCategoryTotals> createState() => _FinanceCategoryTotalsState();
}

class _FinanceCategoryTotalsState extends State<FinanceCategoryTotals> {
  /// Раскрытое остаётся раскрытым и в соседнем месяце: их листают, чтобы
  /// сравнить.
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final categories = widget.categories;
    return AnimatedSize(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FinanceCategoryBar(categories: categories),
          ),
          LedgerRow(
            date: false,
            split: false,
            ruled: _open,
            child: DisclosureRow(
              key: const ValueKey('finance_categories_toggle'),
              label: strings.financeByCategory,
              open: _open,
              onTap: () => setState(() => _open = !_open),
            ),
          ),
          if (_open)
            for (final (index, category) in categories.indexed)
              LedgerRow(
                date: false,
                split: false,
                ruled: index < categories.length - 1,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 7),
                  child: FinanceNameAmount(
                    mark: financeCategoryColor(index),
                    name: category.name,
                    amount: strings.money(
                      category.amount.toString(),
                      widget.currencyCode,
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
