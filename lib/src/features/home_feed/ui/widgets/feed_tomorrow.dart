import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../memory_items/memory_items.dart';
import '../../state/feed_plan_provider.dart';
import 'feed_group_divider.dart';

/// Что ждёт завтра: такие же листки на стене, как у сегодняшнего дня, но не
/// больше одного ряда. Подпись над ними листает на завтрашний день.
class FeedTomorrow extends ConsumerWidget {
  const FeedTomorrow({required this.onOpenDay, super.key});

  final VoidCallback onOpenDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(feedTomorrowProvider);
    if (ids.isEmpty) return const SizedBox.shrink();
    final strings = AppStrings.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = memoryStickerColumns(constraints.maxWidth);
        final rest = ids.length - columns;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NotebookPressable(
              key: const ValueKey('feed_tomorrow'),
              onTap: onOpenDay,
              keyboard: true,
              child: FeedGroupDivider(
                label: rest > 0
                    ? '${strings.tomorrow}, ${strings.feedAndMore(rest)}'
                    : strings.tomorrow,
                trailingIcon: AppIcons.chevron,
              ),
            ),
            MemoryStickerWrap(
              itemIds: ids.take(columns).toList(),
              columns: columns,
              stamp: StickerStamp.time,
            ),
          ],
        );
      },
    );
  }
}
