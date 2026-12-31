import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../state/feed_providers.dart';

/// Подписи ленты: период на странице и разделители групп.
///
/// Все они собраны здесь, потому что одну и ту же дату лента показывает в трёх
/// местах и подписи должны совпадать.

/// Что лежит на странице: день, месяц или год. Год у дня пишется, только если
/// он не текущий.
String feedPeriodTitle(
  BuildContext context,
  FeedViewState view,
  DateTime today,
) {
  final strings = AppStrings.of(context);
  if (view.allDates) return strings.feed;
  final locale = strings.locale.languageCode;
  final day = view.anchorDate;
  final formatted = switch (view.filter.recurringFrequency) {
    null when day.year != today.year =>
      DateFormat.yMMMMEEEEd(locale).format(day),
    null => DateFormat(
        locale == 'ru' ? 'EEEE, d MMMM' : 'EEEE, MMMM d',
        locale,
      ).format(day),
    RecurrenceFrequency.monthly => DateFormat.yMMMM(locale).format(day),
    RecurrenceFrequency.yearly =>
      locale == 'ru' ? '${day.year} год' : '${day.year}',
  };
  return _capitalize(formatted);
}

/// Живая строка ленты: как идёт показанный период.
String? feedLiveLine(
  AppStrings strings,
  FeedViewState view,
  DayPlan? plan,
  DateTime now,
) {
  if (plan == null) return strings.allDates;
  final state = switch (plan) {
    DayPlan(total: 0) => null,
    DayPlan(left: 0) => strings.feedAllDone,
    _ => strings.feedLeft(plan.left),
  };
  final lead = switch (view.filter.recurringFrequency) {
    RecurrenceFrequency.monthly => strings.monthlyRecurring,
    RecurrenceFrequency.yearly => strings.yearlyRecurring,
    null => switch (_daysBetween(now, view.anchorDate)) {
        0 => strings.greeting(now.hour),
        1 => strings.tomorrow,
        -1 => strings.yesterday,
        _ => null,
      },
  };
  if (lead == null || state == null) return lead ?? state;
  // Приветствие кончается восклицательным знаком, остальное — точкой.
  return lead.endsWith('!') ? '$lead $state' : '$lead. $state';
}

int _daysBetween(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day)
        .difference(DateTime.utc(from.year, from.month, from.day))
        .inDays;

/// Подпись разделителя внутри раскрытого периода.
String feedGroupLabel(BuildContext context, FeedFilter filter, DateTime period,
    {bool allDates = false}) {
  if (allDates) return feedFullDayLabel(context, period);
  final locale = Localizations.localeOf(context).languageCode;
  final value = filter.recurringFrequency == RecurrenceFrequency.yearly
      ? DateFormat.MMMM(locale).format(period)
      : DateFormat(locale == 'ru' ? 'd MMMM, EEEE' : 'EEEE, MMMM d', locale)
          .format(period);
  return _capitalize(value);
}

/// День полностью, с годом: среди всех дат год бывает и не текущий.
String feedFullDayLabel(BuildContext context, DateTime day) {
  final locale = Localizations.localeOf(context).languageCode;
  return _capitalize(DateFormat.yMMMMEEEEd(locale).format(day));
}

String _capitalize(String value) {
  if (value.isEmpty) return value;
  return '${value[0].toUpperCase()}${value.substring(1)}';
}
