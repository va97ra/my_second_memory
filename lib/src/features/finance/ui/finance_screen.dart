import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/finance_controller.dart';
import '../state/finance_preferences.dart';
import '../state/finance_search.dart';
import 'widgets/finance_month_header.dart';
import 'widgets/finance_month_view.dart';
import 'widgets/finance_search_view.dart';

/// Деньги месяца. Месяцы листаются бумагой, пальцем или стрелками; лупа ищет
/// операции по всем месяцам сразу.
class FinanceScreen extends ConsumerStatefulWidget {
  const FinanceScreen({super.key});

  @override
  ConsumerState<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends ConsumerState<FinanceScreen> {
  final GlobalKey<PageLeavesState> _leaves = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final searching =
        ref.watch(financeSearchProvider.select((search) => search.isOpen));
    return WarmGradientBackground(
      child: searching
          ? const FinanceSearchView()
          : PageLeaves(
              key: _leaves,
              swipeKey: const ValueKey('finance_month_swipe_area'),
              onStep: ref.read(financeMonthProvider.notifier).shift,
              child: FinanceMonthView(
                header: FinanceMonthHeader(
                  currency: ref.watch(financeCurrencyProvider),
                  month: ref.watch(financeMonthProvider),
                  spendingChange: ref.watch(financeMonthLedgerProvider
                      .select((ledger) => ledger.spendingChange)),
                  onMonthDelta: (step) => _leaves.currentState?.turnBy(step),
                  onSearch: ref.read(financeSearchProvider.notifier).toggle,
                ),
              ),
            ),
    );
  }
}
