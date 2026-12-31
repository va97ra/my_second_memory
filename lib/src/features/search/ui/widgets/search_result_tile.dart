import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../shared/ui/signed_money.dart';
import '../open_search_result.dart';
import '../search_labels.dart';
import 'search_snippet.dart';

class SearchResultTile extends ConsumerWidget {
  const SearchResultTile(
      {super.key, required this.record, required this.query});

  final SearchRecord record;
  final MemorySearch query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final section = record.section;
    final operation = record.operation;
    final date = record.date;
    final label = [
      section.label(strings),
      if (date != null)
        DateFormat.yMMMd(Localizations.localeOf(context).languageCode)
            .format(date),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: NotebookPressable(
          keyboard: true,
          key: ValueKey('result_${section.name}_${record.id}'),
          onTap: () => openSearchResult(context, ref, record),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
            child: Row(children: [
              Expanded(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Icon(section.icon,
                        size: 17, color: colors.onSurfaceVariant),
                    const SizedBox(width: 6),
                    Expanded(
                        child: Text(label,
                            style: theme.textTheme.labelMedium
                                ?.copyWith(color: colors.onSurfaceVariant))),
                  ]),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      if (record.text.title.isNotEmpty)
                        SearchSnippet(
                            text: record.text.title, query: query, title: true),
                      if (operation != null)
                        SignedMoney(
                          amount: operation.amount,
                          currencyCode: operation.currencyCode,
                          income: operation.kind == FinanceEntryKind.income,
                          style: theme.textTheme.titleSmall,
                          ground: colors.surface,
                        ),
                    ],
                  ),
                  if (record.text.detail.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    SearchSnippet(text: record.text.detail, query: query),
                  ],
                ],
              )),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded,
                  size: 18, color: colors.onSurfaceVariant),
            ]),
          ),
        ),
      ),
    );
  }
}
