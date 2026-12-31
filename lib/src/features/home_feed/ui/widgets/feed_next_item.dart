import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../navigation/page_navigation.dart';
import '../../../../shared/state/clock_provider.dart';

/// Ближайшее дело: когда, какое и что за ним. Нажатие раскрывает запись.
class FeedNextItem extends ConsumerWidget {
  const FeedNextItem({
    required this.plan,
    required this.namesDay,
    required this.centered,
    required this.onGoToToday,
    super.key,
  });

  final DayPlan plan;

  /// Называть ли день дела: на странице месяца и года он у каждого свой, а
  /// страницу дня уже назвала шапка.
  final bool namesDay;
  final bool centered;
  final VoidCallback? onGoToToday;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final next = plan.next;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );
    final now = ref.watch(minuteProvider);
    final kicker = next == null ? null : _when(strings, next, now);
    final detail = next == null ? null : _detail(strings, next, now);
    final text = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment:
          centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        if (kicker != null) Text(kicker, maxLines: 1, style: muted),
        Text(
          next?.title ??
              (plan.total == 0 ? strings.feedFreeDay : strings.feedAllDone),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
        ),
        if (detail != null && onGoToToday == null)
          Text(
            detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: muted,
          ),
      ],
    );
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NotebookPressable(
          key: const ValueKey('feed_next_item'),
          onTap: next == null
              ? null
              : () => context
                  .openPage('/memory/item/${Uri.encodeComponent(next.id)}'),
          child: text,
        ),
        if (onGoToToday case final goToToday?) _today(context, goToToday),
      ],
    );
  }

  Widget _today(BuildContext context, VoidCallback onTap) {
    final strings = AppStrings.of(context);
    return Align(
      alignment: centered ? Alignment.center : Alignment.centerLeft,
      child: NotebookPressable(
        key: const ValueKey('feed_return_to_today'),
        onTap: onTap,
        keyboard: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                AppIcons.today,
                size: 18,
                color: SectionScope.of(context).ink(context),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  strings.backToToday,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: SectionScope.of(context).ink(context),
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Строка над названием: через сколько, а у дела не на сегодня — когда.
  String _when(AppStrings strings, MemoryItem item, DateTime now) {
    final locale = strings.locale.languageCode;
    final time = _timeOf(item);
    if (!isSameDay(item.memoryDate, now)) {
      final day =
          namesDay ? DateFormat.MMMMd(locale).format(item.memoryDate) : null;
      if (day != null || time != null) {
        return [if (day != null) day, if (time != null) time].join(', ');
      }
    }
    if (time == null) return item.type.label(locale);
    final left = item.timeMinutes! - (now.hour * 60 + now.minute);
    if (left == 0) return strings.feedNow;
    return left < 0 ? time : strings.feedIn(left);
  }

  String? _detail(AppStrings strings, MemoryItem item, DateTime now) {
    final time = isSameDay(item.memoryDate, now) ? _timeOf(item) : null;
    final after = plan.afterNext;
    final then =
        after == null ? null : strings.feedThen(_timeOf(after), after.title);
    if (time == null || then == null) return time ?? then;
    return '$time, $then';
  }

  static String? _timeOf(MemoryItem item) {
    final minutes = item.timeMinutes;
    return minutes == null ? null : formatMinutesOfDay(minutes);
  }
}
