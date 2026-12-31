import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../memory_items/memory_items.dart';
import '../../recurrence/recurrence.dart';
import '../state/feed_layout_provider.dart';
import '../state/feed_providers.dart';
import 'widgets/feed_page.dart';
import 'widgets/feed_page_shell.dart';

/// Лента: страница выбранного периода. Её листают стрелками и пальцем.
class HomeFeedScreen extends ConsumerStatefulWidget {
  const HomeFeedScreen({super.key});

  @override
  ConsumerState<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends ConsumerState<HomeFeedScreen> {
  final GlobalKey<PageLeavesState> _leaves = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final loadState = ref.watch(memoryItemsLoadProvider);
    ref.watch(recurrenceLoadProvider);
    final view = ref.watch(feedViewProvider);
    final layout = ref.watch(feedLayoutProvider);

    return FeedPageShell(
      page: _page(view: view, layout: layout, loadState: loadState),
    );
  }

  Widget _page({
    required FeedViewState view,
    required FeedLayout layout,
    required AsyncValue<void> loadState,
  }) {
    return PageLeaves(
      key: _leaves,
      swipeKey: const ValueKey('feed_period_swipe_area'),
      onStep: view.searching || view.allDates
          ? null
          : ref.read(feedViewProvider.notifier).movePeriod,
      child: FeedPage(
        view: view,
        layout: layout,
        loadState: loadState,
        onGoToToday: view.showsPeriodOf(DateTime.now()) ? null : _goToToday,
        onFilterSelected: (filter) =>
            ref.read(feedViewProvider.notifier).selectFilter(filter),
        onPickDate: _pickDate,
        onMovePeriod: (step) => _leaves.currentState?.turnBy(step),
      ),
    );
  }

  /// Открывает любой день, не листая ленту по одному.
  Future<void> _pickDate() async {
    final view = ref.read(feedViewProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: view.anchorDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    ref.read(feedViewProvider.notifier).selectDate(picked);
  }

  Future<void> _goToToday() async {
    final view = ref.read(feedViewProvider);
    if (view.showsPeriodOf(DateTime.now())) return;
    // Сегодня почти всегда позади открытой страницы, поэтому лист падает
    // назад, а не переворачивается вперёд.
    final now = DateTime.now();
    await _leaves.currentState?.turnTo(
      forward: !view.anchorDate.isAfter(DateTime(now.year, now.month, now.day)),
      switchContent: () => ref.read(feedViewProvider.notifier).goToToday(),
    );
  }
}
