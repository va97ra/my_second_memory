import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/ui/memory_card/sticker_paper.dart';
import '../../state/feed_plan_provider.dart';
import '../../state/feed_providers.dart';
import 'feed_next_item.dart';

/// Карточка дня над записями: сколько сделано, что дальше и стрелки к соседним
/// дням по краям.
class FeedPeriodCard extends ConsumerWidget {
  const FeedPeriodCard({
    required this.onPrevious,
    required this.onNext,
    required this.onGoToToday,
    super.key,
  });

  final VoidCallback onPrevious;
  final VoidCallback onNext;

  /// `null` — сегодняшний день и так на экране.
  final VoidCallback? onGoToToday;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(feedPlanProvider);
    if (plan == null) return const SizedBox.shrink();
    final strings = AppStrings.of(context);
    final section = SectionScope.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        StickerPaper.gridEdge,
        0,
        StickerPaper.gridEdge,
        4,
      ),
      child: NotebookCardSurface(
        key: const ValueKey('feed_period_card'),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 82),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _arrow(
                  const ValueKey('feed_previous_period'),
                  AppIcons.prev,
                  strings.previousPeriod,
                  onPrevious,
                ),
                if (plan.total > 0) ...[
                  Center(
                    child: ProgressRing(
                      share: plan.share,
                      color: section.color(context),
                      label: '${plan.done}/${plan.total}',
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: FeedNextItem(
                      plan: plan,
                      namesDay: ref.watch(feedViewProvider.select(
                        (view) => view.filter.recurringFrequency != null,
                      )),
                      centered: plan.total == 0,
                      onGoToToday: onGoToToday,
                    ),
                  ),
                ),
                _arrow(
                  const ValueKey('feed_next_period'),
                  AppIcons.next,
                  strings.nextPeriod,
                  onNext,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _arrow(Key key, IconData icon, String label, VoidCallback onTap) =>
      Builder(
        builder: (context) => Tooltip(
          message: label,
          child: NotebookPressable(
            key: key,
            onTap: onTap,
            keyboard: true,
            child: SizedBox(
              width: 44,
              child: Center(
                child: Icon(
                  icon,
                  size: 22,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      );
}
