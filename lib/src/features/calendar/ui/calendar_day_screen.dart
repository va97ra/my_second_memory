import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../navigation/page_navigation.dart';
import '../../../shared/ui/screen_chrome.dart';
import '../../memory_items/memory_items.dart';
import '../../recurrence/recurrence.dart';
import '../../shopping/shopping.dart';
import '../state/calendar_month_data.dart';
import '../state/holiday_providers.dart';
import 'widgets/day_records_list.dart';
import 'widgets/day_shopping_strip.dart';
import 'widgets/day_timeline.dart';
import 'widgets/holiday_summary_card.dart';
import 'widgets/production_day_status.dart';

/// День календаря: что на него записано, кто в этот день работает и какие
/// праздники приходятся на него.
class CalendarDayScreen extends ConsumerWidget {
  const CalendarDayScreen(
      {super.key, required this.date, this.onNext, this.focus});

  final DateTime date;
  final ValueChanged<DayTimelineFocus>? onNext;
  final DayTimelineFocus? focus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = Localizations.localeOf(context).languageCode;
    final next = calendarDayOffset(date, 1);
    final items = ref
        .watch(calendarSpanningItemsProvider(
          RecurrenceRange(dateOnly(date), next),
        ))
        .toList()
      ..sort(compareByVisibleTime);
    // На шкале живёт только то, у чего есть время. Остальное — полосой сверху,
    // иначе записка без времени просто пропала бы с экрана дня.
    final timed =
        items.where((item) => item.timeMinutes != null).toList(growable: false);
    final untimed = [
      for (final item in items)
        if (item.timeMinutes == null && isSameDay(item.memoryDate, date)) item,
    ];
    final shopping = ref.watch(shoppingListsForDayProvider(date));
    final untimedShopping = [
      for (final list in shopping)
        if (list.startMinutes == null) list.id,
    ];
    final holidays = ref.watch(holidaysForDayProvider(date));

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: _appBar(context, locale),
      body: WarmGradientBackground(
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              ProductionDayStatus(date: date),
              if (untimedShopping.isNotEmpty)
                DayShoppingStrip(listIds: untimedShopping),
              if (untimed.isNotEmpty)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 148),
                  child: DayRecordsList(
                    itemIds: [for (final item in untimed) item.id],
                  ),
                ),
              Expanded(
                child: DayTimeline(
                  date: date,
                  focus: focus,
                  onNext: onNext ??
                      (_) => context.openPage(
                            '/calendar/day?date=${calendarDateStringKey(next)}',
                          ),
                  items: timed,
                  shopping: [
                    ...shopping,
                    for (final list
                        in ref.watch(shoppingListsForDayProvider(next)))
                      if (isSameDay(list.plannedOn!, next)) list,
                  ],
                  onCreate: (from, to) => _openNewRecord(
                    context,
                    fromMinutes: from,
                    toMinutes: to,
                  ),
                ),
              ),
              if (holidays.isNotEmpty)
                HolidaySummaryCard(
                  holidays: holidays,
                  date: date,
                  locale: locale,
                ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _appBar(BuildContext context, String locale) {
    return AppPageAppBar(
      fallbackLocation: '/calendar',
      hint: AppStrings.of(context).dayPageHint,
      last: IconButton(
        key: const ValueKey('calendar_day_add'),
        tooltip: AppStrings.of(context).addRecordOn(
          DateFormat.yMMMMd(locale).format(date),
        ),
        style: sectionIconButtonStyle(context),
        icon: const Icon(Icons.add_rounded, size: 24),
        onPressed: () => _openNewRecord(context),
      ),
      title: Text(DateFormat.MMMMd(locale).format(date)),
      live: Text(
        '${toBeginningOfSentenceCase(DateFormat.EEEE(locale).format(date))} · ${date.year}',
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(
          height: 1,
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
    );
  }

  void _openNewRecord(
    BuildContext context, {
    int? fromMinutes,
    int? toMinutes,
  }) {
    final day = calendarDateStringKey(date);
    final range = fromMinutes == null || toMinutes == null
        ? ''
        : '&from=$fromMinutes&to=$toMinutes';
    context.openPage('/memory/new?date=$day$range');
  }
}
