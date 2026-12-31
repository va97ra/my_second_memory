import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../shared/ui/chrome/main_page_header.dart';

/// Шапка финансов: месяц, как он идёт против прошлого, лупа и стрелки месяца.
class FinanceMonthHeader extends StatelessWidget {
  const FinanceMonthHeader({
    required this.currency,
    required this.month,
    required this.spendingChange,
    required this.onMonthDelta,
    required this.onSearch,
    super.key,
  });

  final String currency;
  final DateTime month;

  final FinanceSpendingChange? spendingChange;
  final ValueChanged<int> onMonthDelta;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final locale = Localizations.localeOf(context).toString();
    final thisYear = month.year == DateTime.now().year;
    return MainPageHeader(
      rowKey: const ValueKey('finance_header_card'),
      hint: strings.financePageHint,
      title: toBeginningOfSentenceCase(
        DateFormat(thisYear ? 'LLLL' : 'LLLL yyyy', locale).format(month),
      ),
      live: _comparison(strings),
      actions: [
        IconButton(
          key: const ValueKey('finance_search'),
          tooltip: strings.financeSearchHint,
          onPressed: onSearch,
          icon: const Icon(AppIcons.search, size: 22),
          style: notebookIconButtonStyle(),
        ),
        IconButton(
          key: const ValueKey('finance_previous_month'),
          tooltip: strings.previousMonth,
          onPressed: () => onMonthDelta(-1),
          icon: const Icon(AppIcons.prev, size: 24),
          style: notebookIconButtonStyle(),
        ),
      ],
      last: IconButton(
        key: const ValueKey('finance_next_month'),
        tooltip: strings.nextMonth,
        onPressed: () => onMonthDelta(1),
        icon: const Icon(AppIcons.next, size: 24),
        style: notebookIconButtonStyle(),
      ),
    );
  }

  String? _comparison(AppStrings strings) {
    final change = spendingChange;
    if (change == null) return null;
    final before = month.month == 1 ? 12 : month.month - 1;
    if (change.isSame) return strings.financeSameSpending(before);
    final amount = strings.money(change.amount, currency);
    return change.isMore
        ? strings.financeMoreSpending(amount, before)
        : strings.financeLessSpending(amount, before);
  }
}
