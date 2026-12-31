import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../search/search.dart';
import '../../state/finance_search.dart';
import '../finance_entry_editing.dart';
import 'finance_found_month.dart';
import 'finance_month_view.dart';
import 'finance_search_header.dart';
import 'finance_loading.dart';
import '../../state/finance_controller.dart';

/// Финансы с открытой лупой: строка поиска стоит наверху, под ней находки
/// месяц за месяцем. Пока слово не набрано, внизу открытый месяц.
class FinanceSearchView extends ConsumerWidget {
  const FinanceSearchView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final search = ref.watch(financeSearchProvider);
    final controller = ref.read(financeSearchProvider.notifier);
    final entries = ref.watch(financeEntriesLoadProvider);
    final months = ref.watch(financeFoundProvider);
    return Column(
      children: [
        PageColumn(
          child: FinanceSearchHeader(
            query: search.query,
            onSearch: controller.search,
            onClose: controller.toggle,
          ),
        ),
        Expanded(
          child: entries.isLoading || entries.hasError
              ? const FinanceLoading(budgets: false)
              : SectionSearch(
                  section: SearchSection.finance,
                  bar: search,
                  onSearch: controller.search,
                  found: months.isNotEmpty,
                  child: search.hasQuery
                      ? ListView.builder(
                          key: const ValueKey('finance_found'),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          itemCount: months.length,
                          itemBuilder: (context, index) => FinanceFoundMonth(
                            key: ValueKey((
                              months[index].month,
                              months[index].currency,
                            )),
                            month: months[index],
                            onEdit: (entry) =>
                                editFinanceEntry(context, ref, entry),
                          ),
                        )
                      : const FinanceMonthView(),
                ),
        ),
      ],
    );
  }
}
