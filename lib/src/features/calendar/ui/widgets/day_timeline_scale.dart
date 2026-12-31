import 'dart:math' as math;

import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'day_timeline_geometry.dart';
import 'day_timeline_hour_rules.dart';

/// Две шкалы прокручиваются как одна. Дата остаётся видна, даже когда
/// начало следующего дня уже ушло за верхнюю границу экрана.
class DayTimelineScale extends StatelessWidget {
  const DayTimelineScale({
    super.key,
    required this.scroll,
    required this.date,
    required this.onTap,
    required this.onNext,
    required this.children,
  });

  final ScrollController scroll;
  final DateTime? date;
  final void Function(int start, bool tomorrow) onTap;
  final ValueChanged<int> onNext;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final next = date == null ? null : calendarDayOffset(date!, 1);
    final locale = Localizations.localeOf(context).languageCode;
    final title = next == null
        ? AppStrings.of(context).nextCalendarDay
        : toBeginningOfSentenceCase(DateFormat.MMMMEEEEd(locale).format(next));
    final colors = Theme.of(context).colorScheme;
    final rules = HourRulesPainter(context);
    return NotebookPaperFill(
      child: SingleChildScrollView(
        controller: scroll,
        child: SizedBox(
          height: dayTimelineHeight,
          child: Stack(children: [
            for (final tomorrow in [false, true])
              Positioned(
                top: tomorrow ? dayTimelineNextTop : 0,
                height: dayTimelineDayHeight,
                left: 0,
                right: 0,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) => onTap(
                    dayTimelineMinutesAt(details.localPosition.dy).clamp(
                        0, CalendarInterval.day - dayTimelineTapStepMinutes),
                    tomorrow,
                  ),
                  child: CustomPaint(painter: rules),
                ),
              ),
            Positioned(
              top: dayTimelineDayHeight,
              left: 0,
              right: 0,
              height: dayTimelineDividerHeight,
              child: ColoredBox(color: colors.primaryContainer),
            ),
            ...children,
            ListenableBuilder(
              listenable: scroll,
              builder: (context, child) {
                final pixels = scroll.hasClients && scroll.position.hasPixels
                    ? scroll.offset
                    : 0.0;
                final top = math.max(dayTimelineDayHeight, pixels);
                // У самой полуночи правая часть полосы остаётся под флажок.
                return Positioned(
                  top: top,
                  left: 0,
                  right: top == dayTimelineDayHeight ? 110 : 0,
                  height: dayTimelineDividerHeight,
                  child: Material(
                    color: colors.primaryContainer,
                    child: InkWell(
                      key: const ValueKey('timeline_next_day'),
                      onTap: () => onNext(
                          dayTimelineMinutesAt(top - dayTimelineDayHeight)),
                      child: child,
                    ),
                  ),
                );
              },
              child: Row(children: [
                const SizedBox(width: 8),
                Icon(Icons.calendar_today_rounded,
                    color: colors.onPrimaryContainer, size: 17),
                const SizedBox(width: 8),
                Flexible(
                    child: Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: colors.onPrimaryContainer,
                            fontWeight: FontWeight.w800))),
                Icon(Icons.chevron_right_rounded,
                    color: colors.onPrimaryContainer),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
