import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/state/clock_provider.dart';
import '../../../search/search.dart';
import '../../state/feed_layout_provider.dart';
import '../../state/feed_plan_provider.dart';
import '../../state/feed_providers.dart';
import '../feed_labels.dart';
import 'feed_body.dart';
import 'feed_header.dart';
import 'feed_period_card.dart';
import 'feed_tomorrow.dart';

/// Страница ленты: шапка и содержимое на одном листе.
class FeedPage extends ConsumerWidget {
  const FeedPage({
    super.key,
    required this.view,
    required this.layout,
    required this.loadState,
    required this.onGoToToday,
    required this.onFilterSelected,
    required this.onMovePeriod,
    required this.onPickDate,
  });

  final FeedViewState view;
  final FeedLayout layout;
  final AsyncValue<void> loadState;
  final VoidCallback? onGoToToday;
  final ValueChanged<FeedFilter> onFilterSelected;
  final ValueChanged<int> onMovePeriod;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dated = !view.allDates;
    final feed = ref.read(feedViewProvider.notifier);
    final strings = AppStrings.of(context);
    final now = ref.watch(minuteProvider);
    final day = dated && view.filter.recurringFrequency == null;
    final body = FeedBody(
      allDates: view.allDates,
      searching: view.hasQuery,
      filter: view.filter,
      layout: layout,
      loadState: loadState,
      head: dated
          ? Appear(
              child: FeedPeriodCard(
                onPrevious: () => onMovePeriod(-1),
                onNext: () => onMovePeriod(1),
                onGoToToday: onGoToToday,
              ),
            )
          : null,
      foot: day && onGoToToday == null
          ? Appear(
              order: 2,
              child: FeedTomorrow(onOpenDay: () => onMovePeriod(1)),
            )
          : null,
    );
    return Column(
      children: [
        FeedHeader(
          searching: view.searching,
          hint: strings.feedPageHint,
          searchHint: strings.searchAllDates,
          onToggleSearch: feed.toggleSearch,
          searchQuery: view.searchQuery,
          onSearch: feed.search,
          title: feedPeriodTitle(context, view, now),
          live: feedLiveLine(strings, view, ref.watch(feedPlanProvider), now),
          filter: view.filter,
          filters: FeedFilter.values,
          onFilterSelected: onFilterSelected,
          onPickDate: dated ? onPickDate : null,
          onGoToToday: dated || view.searching ? null : onGoToToday,
        ),
        Expanded(
          child: SectionSearch(
            section: SearchSection.feed,
            bar: view.search,
            onSearch: feed.search,
            found: layout.itemCount > 0,
            child: body,
          ),
        ),
      ],
    );
  }
}
