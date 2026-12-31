import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'day_timeline_card.dart';
import 'day_timeline_geometry.dart';

/// Обе части одного листа находятся под одним обработчиком жеста. Разрыв
/// между ними занимает дата, он никогда не добавляется к длительности.
class DayTimelinePaper extends StatelessWidget {
  const DayTimelinePaper({
    super.key,
    required this.start,
    required this.end,
    required this.accent,
    required this.selected,
    required this.body,
    this.dayOffset = 0,
    this.done = false,
  });

  final int start;
  final int end;
  final int dayOffset;
  final Color accent;
  final bool selected;
  final bool done;
  final Widget Function(double height) body;

  @override
  Widget build(BuildContext context) {
    final span = dayTimelineDisplaySpan(start, end, dayOffset: dayOffset);
    const day = CalendarInterval.day;
    final split = dayOffset == 0 && end > day;
    final overnight = end > day || dayOffset < 0;
    final strings = AppStrings.of(context);
    final first = '${strings.overnightStart} · ${formatClockRange(start, day)}';
    final second =
        '${strings.overnightContinuation} · ${formatClockRange(0, end - day)}';

    Widget piece(int minutes, String? caption) {
      final height = dayTimelineOffsetOf(minutes);
      final labelHeight = caption == null
          ? 0.0
          : height < 36
              ? height
              : 19.0;
      return SizedBox(
        height: height,
        child: DayTimelineCard(
          accent: accent,
          selected: selected,
          done: done,
          child: caption == null
              ? body(height)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: labelHeight,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 1),
                      alignment: Alignment.centerLeft,
                      color: accent.withValues(alpha: .13),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(caption,
                            maxLines: 1,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(fontWeight: FontWeight.w800)),
                      ),
                    ),
                    if (height > labelHeight)
                      Expanded(child: body(height - labelHeight)),
                  ],
                ),
        ),
      );
    }

    if (!split) {
      return piece(
          span.end - span.start,
          !overnight
              ? null
              : dayOffset < 0
                  ? second
                  : first);
    }
    return Column(children: [
      piece(day - span.start, first),
      const SizedBox(height: dayTimelineDividerHeight),
      piece(span.end - day, second),
    ]);
  }
}
