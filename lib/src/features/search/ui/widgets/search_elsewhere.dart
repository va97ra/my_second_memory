import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/search_providers.dart';
import 'search_load_notice.dart';
import 'search_result_tile.dart';

/// На странице такого слова нет. Если оно есть в другом разделе, ниже сразу
/// сами записи: их открывают отсюда.
class SearchElsewhere extends ConsumerWidget {
  const SearchElsewhere({
    super.key,
    required this.section,
    required this.query,
  });

  final SearchSection section;
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final load = ref.watch(searchLoadProvider);
    final records = ref.watch(foundElsewhereProvider((section, query)));
    final search = MemorySearch(query);
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 32, 16, 12),
          sliver: SliverToBoxAdapter(
            child: Column(
              spacing: 6,
              children: [
                if (load.loading)
                  const CircularProgressIndicator()
                else ...[
                  Text(
                    strings.feedNothingFound,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                  if (records.isEmpty)
                    Text(
                      strings.noResultsHint,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
                if (load.failed.isNotEmpty)
                  SearchLoadNotice(failed: load.failed),
              ],
            ),
          ),
        ),
        if (records.isNotEmpty) ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            sliver: SliverToBoxAdapter(
              child: Text(
                strings.foundElsewhere,
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
            sliver: SliverList.builder(
              itemCount: records.length,
              itemBuilder: (context, index) =>
                  SearchResultTile(record: records[index], query: search),
            ),
          ),
        ],
      ],
    );
  }
}
