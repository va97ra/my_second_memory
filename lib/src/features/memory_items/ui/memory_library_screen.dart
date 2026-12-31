import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/ui/chrome/main_page_header.dart';
import '../../../shared/ui/memory_filter_button.dart';
import '../state/memory_item_selectors.dart';
import 'widgets/memory_sticker.dart';
import 'widgets/memory_sticker_grid.dart';

/// Архив использует те же листки, что и лента. Пустой архив — чистая страница.
class MemoryLibraryScreen extends ConsumerStatefulWidget {
  const MemoryLibraryScreen({super.key});

  @override
  ConsumerState<MemoryLibraryScreen> createState() =>
      _MemoryLibraryScreenState();
}

class _MemoryLibraryScreenState extends ConsumerState<MemoryLibraryScreen> {
  FeedFilter _filter = FeedFilter.all;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final ids = [
      for (final item in ref.watch(archivedMemoryItemsProvider))
        if (matchesFeedFilter(item, _filter)) item.id,
    ];

    return WarmGradientBackground(
      child: Column(
        children: [
          MainPageHeader(
            title: strings.memoryArchive,
            backLocation: '/settings',
            hint: strings.archivePageHint,
            actions: [
              MemoryFilterButton(
                filters: [FeedFilter.all, ...FeedFilter.byMemoryType],
                selected: _filter,
                onSelected: (filter) => setState(() => _filter = filter),
              ),
            ],
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => CustomScrollView(
                slivers: [
                  MemoryStickerGrid(
                    itemIds: ids,
                    columns: memoryStickerColumns(constraints.maxWidth),
                    stamp: StickerStamp.dayAndTime,
                  ),
                  const SliverPadding(padding: EdgeInsets.only(bottom: 20)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
