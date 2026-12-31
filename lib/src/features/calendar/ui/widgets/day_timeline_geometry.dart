import 'dart:math' as math;

import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';

/// Час шкалы дня в пикселях. От него считается всё остальное.
const double dayTimelineHourHeight = 64;

/// Куда встаёт рамка по нажатию на пустое место: палец точнее не попадёт.
const int dayTimelineTapStepMinutes = 15;

/// Шаг, когда рамку или запись тянут: видно время, и можно попасть в минуту.
const int dayTimelineDragStepMinutes = 1;

/// Наименьшая длительность таблички.
///
/// Меньше нельзя не из-за пикселей, а потому что на четверти часа подпись
/// умещается в одну строку, а на пяти минутах уже нет.
const int dayTimelineMinLengthMinutes = 15;

/// Полоса с часами слева.
const double dayTimelineGutterWidth = 52;

/// Сдвиг вложенной таблички. Наехавшая ложится поверх и правее, как в
/// календарях: делить ширину пополам нельзя — у смены внутри может лежать
/// весь день, и обе половины станут нечитаемыми.
const double dayTimelineCascadeIndent = 18;

const int _minutesInDay = CalendarInterval.day;
const double dayTimelineDayHeight = 24 * dayTimelineHourHeight;
const double dayTimelineDividerHeight = 40;
const double dayTimelineNextTop =
    dayTimelineDayHeight + dayTimelineDividerHeight;
const double dayTimelineHeight = dayTimelineNextTop + dayTimelineDayHeight;

/// У короткой записи растёт только листок. У полуночи место под строку
/// берём выше, чтобы листок целиком оставался на шкале. Время для флажков
/// и сохранения остаётся тем, которое выбрал человек.
({int start, int end}) dayTimelineDisplaySpan(int start, int end,
    {int dayOffset = 0}) {
  const min = dayTimelineMinLengthMinutes;
  if (dayOffset < 0) {
    return (start: 0, end: (end - _minutesInDay).clamp(min, _minutesInDay));
  }
  final top = start.clamp(0, _minutesInDay - min);
  if (dayOffset > 0) {
    return (
      start: _minutesInDay + top,
      end: _minutesInDay + end.clamp(top + min, _minutesInDay)
    );
  }
  return (
    start: top,
    end: end > _minutesInDay
        ? math.max(end, _minutesInDay + min)
        : math.max(end, top + min)
  );
}

/// Минуты от полуночи → отступ сверху.
double dayTimelineOffsetOf(int minutes, {bool nextDay = false}) =>
    minutes / 60 * dayTimelineHourHeight +
    (nextDay || minutes > _minutesInDay ? dayTimelineDividerHeight : 0);

/// Отступ сверху → минуты, прижатые к шагу шкалы.
int dayTimelineMinutesAt(
  double offset, {
  int step = dayTimelineTapStepMinutes,
}) {
  final gap =
      (offset - dayTimelineDayHeight).clamp(0.0, dayTimelineDividerHeight);
  final raw = (offset - gap) / dayTimelineHourHeight * 60;
  final snapped = (raw / step).round() * step;
  return snapped.clamp(0, 2 * _minutesInDay);
}

int _draggedTo(int anchor, double travelled) => dayTimelineMinutesAt(
      dayTimelineOffsetOf(anchor) + travelled,
      step: dayTimelineDragStepMinutes,
    );

/// При растяжении оставляем хотя бы четверть часа. Если запись уже короче,
/// до начала движения флажка её длительность не должна меняться.
int _minimumLength(int start, int end) =>
    math.min(dayTimelineMinLengthMinutes, end - start);

/// Куда встанет начало, если его взяли на [anchor] и протянули на [travelled].
int dayTimelineDraggedStart(
  int anchor,
  double travelled, {
  required int end,
}) =>
    _draggedTo(anchor, travelled).clamp(
      math.max(0, end - _minutesInDay),
      math.min(_minutesInDay - 1, end - _minimumLength(anchor, end)),
    );

/// Куда встанет конец. Начало рамки при этом стоит.
int dayTimelineDraggedEnd(
  int anchor,
  double travelled, {
  required int start,
}) =>
    _draggedTo(anchor, travelled)
        .clamp(start + _minimumLength(start, anchor), start + _minutesInDay);

/// При переносе начало остаётся на дате записи, конец может перейти на завтра.
int dayTimelineCarriedStart(int anchor, double travelled) =>
    _draggedTo(anchor, travelled).clamp(0, _minutesInDay - 1);

/// Что лежит табличкой на шкале: запись или закупка.
///
/// Шкала у них общая — они делят одни часы и ложатся каскадом друг на
/// друга, — а открываются и сохраняются каждая своим путём.
sealed class DayTimelineSubject {
  const DayTimelineSubject();

  String get id;
  DateTime? get date;
  int? get startMinutes;
  int? get endMinutes;

  /// Дело сделано или закупка подтверждена.
  bool get isDone;
}

final class DayTimelineRecord extends DayTimelineSubject {
  const DayTimelineRecord(this.item);

  final MemoryItem item;

  @override
  String get id => item.id;

  @override
  DateTime get date => item.memoryDate;

  @override
  int? get startMinutes => item.timeMinutes;

  @override
  int? get endMinutes => item.endMinutes;

  @override
  bool get isDone => item.isDone;
}

final class DayTimelineShopping extends DayTimelineSubject {
  const DayTimelineShopping(this.list);

  final ShoppingList list;

  @override
  String get id => 'shopping:${list.id}';

  @override
  DateTime? get date => list.plannedOn;

  @override
  int? get startMinutes => list.startMinutes;

  @override
  int? get endMinutes => list.endMinutes;

  @override
  bool get isDone => list.isConfirmed;
}

/// Конец отрезка времени, без запаса на подпись.
///
/// У того, что без конца, его нет и в модели: на шкале оно занимает
/// наименьшую табличку, чтобы её было куда нажать.
int dayTimelineEndOf(DayTimelineSubject subject) {
  final start = subject.startMinutes;
  if (start == null) return 0;
  final end = subject.endMinutes;
  if (end != null && end > start) return math.min(end, start + _minutesInDay);
  return math.min(start + dayTimelineMinLengthMinutes, _minutesInDay);
}

/// Табличка на шкале: что на ней, её границы и глубина каскада.
class DayTimelineBlock {
  const DayTimelineBlock({
    required this.subject,
    required this.start,
    required this.end,
    required this.depth,
    this.dayOffset = 0,
  });

  final DayTimelineSubject subject;
  final int start;
  final int end;

  /// Сколько табличек уже идёт под этой. Ноль — лежит на самой бумаге.
  final int depth;

  /// Дата начала относительно открытой страницы. Время всегда от даты начала.
  final int dayOffset;

  ({int start, int end}) get display =>
      dayTimelineDisplaySpan(start, end, dayOffset: dayOffset);
  double get top => dayTimelineOffsetOf(display.start, nextDay: dayOffset > 0);
  double get height => dayTimelineOffsetOf(display.end) - top;
  double get indent => depth * dayTimelineCascadeIndent;

  /// Та же табличка на другом времени: пока её тянут, в хранилище ничего не
  /// менялось.
  DayTimelineBlock movedTo(int newStart, int newEnd) => DayTimelineBlock(
        subject: subject,
        start: newStart,
        end: newEnd,
        depth: depth,
        dayOffset: dayOffset,
      );
}

/// Раскладывает записи и закупки дня по шкале.
///
/// Порядок важен: при одинаковом начале длинная ложится первой, короткая
/// поверх неё. Иначе смена накрыла бы собой все дела внутри себя.
List<DayTimelineBlock> layOutDayTimeline(
  Iterable<MemoryItem> items, {
  DateTime? date,
  Iterable<ShoppingList> shopping = const [],
}) {
  final timed = <DayTimelineSubject>[
    for (final item in items)
      if (item.timeMinutes != null) DayTimelineRecord(item),
    for (final list in shopping)
      if (list.startMinutes != null) DayTimelineShopping(list),
  ];
  final entries = <DayTimelineBlock>[];
  for (final subject in timed) {
    final start = subject.startMinutes!;
    if (start < 0 || start >= _minutesInDay) continue;
    final end = dayTimelineEndOf(subject);
    final source = subject.date;
    final offset = date != null && source != null
        ? dateKey(source).compareTo(dateKey(date))
        : 0;
    if (offset < 0 && end <= _minutesInDay) continue;
    entries.add(DayTimelineBlock(
        subject: subject, start: start, end: end, depth: 0, dayOffset: offset));
  }
  entries.sort((a, b) {
    final byStart = a.display.start.compareTo(b.display.start);
    if (byStart != 0) return byStart;
    final byEnd = b.display.end.compareTo(a.display.end);
    return byEnd != 0 ? byEnd : b.end.compareTo(a.end);
  });

  final blocks = <DayTimelineBlock>[];
  for (final entry in entries) {
    final span = entry.display;
    // Листки могут перекрыться, даже когда сами дела идут одно за другим.
    final depth =
        blocks.where((placed) => placed.display.end > span.start).length;
    blocks.add(
      DayTimelineBlock(
        subject: entry.subject,
        start: entry.start,
        end: entry.end,
        dayOffset: entry.dayOffset,
        depth: depth,
      ),
    );
  }
  return blocks;
}

/// Час в полосе слева: всегда две цифры, чтобы столбик стоял ровно.
String formatDayTimelineHour(int hour) =>
    '${hour.toString().padLeft(2, '0')}:00';

/// Отрезок рамки под пальцем: «09:30 – 15:15».
String formatDayTimelineRange(int start, int end) =>
    formatClockRange(start, end, separator: ' – ');
