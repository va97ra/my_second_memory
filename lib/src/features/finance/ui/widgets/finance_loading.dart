import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/finance_budgets_controller.dart';
import '../../state/finance_controller.dart';

/// Не показываем нулевой баланс вместо ещё не прочитанного журнала.
/// Ошибка отдельного списка лимитов не мешает работе с операциями.
class FinanceLoading extends ConsumerWidget {
  const FinanceLoading({required this.budgets, super.key});
  final bool budgets;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(
        budgets ? financeBudgetsLoadProvider : financeEntriesLoadProvider);
    final strings = AppStrings.of(context);
    if (status.isLoading) {
      return const Center(
          child: Padding(
              padding: EdgeInsets.all(16), child: CircularProgressIndicator()));
    }
    if (!status.hasError) return const SizedBox.shrink();
    return Center(
        child: Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                Semantics(liveRegion: true, child: Text(strings.loadFailed)),
                TextButton.icon(
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(strings.retry),
                  onPressed: () {
                    if (budgets) {
                      ref.invalidate(financeBudgetsControllerProvider);
                      ref.invalidate(financeBudgetsLoadProvider);
                    } else {
                      ref.invalidate(financeControllerProvider);
                      ref.invalidate(financeEntriesLoadProvider);
                    }
                  },
                )
              ],
            )));
  }
}
