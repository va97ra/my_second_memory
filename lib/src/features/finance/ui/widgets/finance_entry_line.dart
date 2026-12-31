import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/ui/signed_money.dart';
import '../../state/finance_controller.dart';

/// Запись в книге: получает идентификатор и читает её сама. Сумма всегда у
/// правого края графы: столбик чисел сравнивают глазами.
class FinanceEntryLine extends ConsumerWidget {
  const FinanceEntryLine({
    required this.entryId,
    required this.onEdit,
    super.key,
  });

  final String entryId;
  final ValueChanged<FinanceEntry> onEdit;

  /// С этой ширины название и сумма стоят на одной строке.
  static const _oneLine = 230.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entry = ref.watch(financeEntryByIdProvider(entryId));
    if (entry == null) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    final name = Text(entry.category, style: text.titleSmall);
    final amount = FittedBox(
      fit: BoxFit.scaleDown,
      child: SignedMoney(
        amount: entry.amount,
        currencyCode: entry.currencyCode,
        income: entry.kind == FinanceEntryKind.income,
        style: text.bodyMedium,
      ),
    );
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return NotebookPressable(
      key: ValueKey('finance_entry_${entry.id}'),
      onTap: () => onEdit(entry),
      keyboard: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
          child: LayoutBuilder(
            builder: (context, box) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 2,
              children: [
                if (box.maxWidth >= _oneLine * scale)
                  Row(
                    spacing: 12,
                    children: [
                      Expanded(child: name),
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: box.maxWidth / 2),
                        child: amount,
                      ),
                    ],
                  )
                else ...[
                  name,
                  Align(alignment: Alignment.centerRight, child: amount),
                ],
                if (entry.description.isNotEmpty)
                  Text(
                    entry.description,
                    style: text.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
