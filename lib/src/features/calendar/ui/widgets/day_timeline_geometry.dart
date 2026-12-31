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

const int _minutesInDay = 24 * 60;

/// Минуты от полуночи → отступ сверху.
double dayTimelineOffsetOf(int minutes) => minutes / 60 * dayTimelineHourHeight;

/// Отступ сверху → минуты, прижатые к шагу шкалы.
int dayTimelineMinutesAt(
  double offset, {
  int step = dayTimelineTapStepMinutes,
}) {
  final raw = offset / dayTimelineHourHeight * 60;
  final snapped = (raw / step).round() * step;
  return snapped.clamp(0, _minutesInDay);
}

int _draggedTo(int anchor, double travelled) => dayTimelineMinutesAt(
      dayTimelineOffsetOf(anchor) + travelled,
      step: dayTimelineDragStepMinutes,
    );

/// Куда встанет начало, если его взяли на [anchor] и протянули на [travelled].
int dayTimelineDraggedStart(
  int anchor,
  double travelled, {
  required int end,
}) =>
    _draggedTo(anchor, travelled).clamp(0, end - dayTimelineMinLengthMinutes);

/// Куда встанет конец. Начало рамки при этом стоит.
int dayTimelineDraggedEnd(
  int anchor,
  double travelled, {
  required int start,
}) =>
    _draggedTo(anchor, travelled)
        .clamp(start + dayTimelineMinLengthMinutes, _minutesInDay);

/// Куда встанет начало рамки длиной [length], которую несут целиком.
int dayTimelineCarriedStart(
  int anchor,
  double travelled, {
  required int length,
}) =>
    _draggedTo(anchor, travelled).clamp(0, _minutesInDay - length);

/// Что лежит табличкой на шкале: запись или закупка.
///
/// Шкала у них общая — они делят одни часы и ложатся каскадом друг на
/// друга, — а открываются и сохраняются каждая своим путём.
sealed class DayTimelineSubject {
  const DayTimelineSubject();

  String get id;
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
  int? get startMinutes => list.startMinutes;

  @override
  int? get endMinutes => list.endMinutes;

  @override
  bool get isDone => list.isConfirmed;
}

/// Конец таблички на шкале.
///
/// У того, что без конца, его нет и в модели: на шкале оно занимает
/// наименьшую табличку, чтобы её было куда нажать.
int dayTimelineEndOf(DayTimelineSubject subject) {
  final start = subject.startMinutes;
  if (start == null) return 0;
  final end = subject.endMinutes ?? start + dayTimelineMinLengthMinutes;
  return end.clamp(start + dayTimelineMinLengthMinutes, _minutesInDay);
}

/// Табличка на шкале: что на ней, её границы и глубина каскада.
class DayTimelineBlock {
  const DayTimelineBlock({
    required this.subject,
    required this.start,
    required this.end,
    required this.depth,
  });

  final DayTimelineSubject subject;
  final int start;
  final int end;

  /// Сколько табличек уже идёт под этой. Ноль — лежит на самой бумаге.
  final int depth;

  double get top => dayTimelineOffsetOf(start);
  double get height => dayTimelineOffsetOf(end) - dayTimelineOffsetOf(start);
  double get indent => depth * dayTimelineCascadeIndent;

  /// Та же табличка на другом времени: пока её тянут, в хранилище ничего не
  /// менялось.
  DayTimelineBlock movedTo(int newStart, int newEnd) => DayTimelineBlock(
        subject: subject,
        start: newStart,
        end: newEnd,
        depth: depth,
      );
}

/// Раскладывает записи и закупки дня по шкале.
///
/// Порядок важен: при одинаковом начале длинная ложится первой, короткая
/// поверх неё. Иначе смена накрыла бы собой все дела внутри себя.
List<DayTimelineBlock> layOutDayTimeline(
  Iterable<MemoryItem> items, {
  Iterable<ShoppingList> shopping = const [],
}) {
  final timed = <DayTimelineSubject>[
    for (final item in items)
      if (item.timeMinutes != null) DayTimelineRecord(item),
    for (final list in shopping)
      if (list.startMinutes != null) DayTimelineShopping(list),
  ]..sort((a, b) {
      final byStart = a.startMinutes!.compareTo(b.startMinutes!);
      if (byStart != 0) return byStart;
      return dayTimelineEndOf(b).compareTo(dayTimelineEndOf(a));
    });

  final blocks = <DayTimelineBlock>[];
  for (final subject in timed) {
    final start = subject.startMinutes!;
    final depth = blocks
        .where((placed) => placed.start <= start && placed.end > start)
        .length;
    blocks.add(
      DayTimelineBlock(
        subject: subject,
        start: start,
        end: dayTimelineEndOf(subject),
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
    '${_hhmm(start)} – ${_hhmm(end)}';

String _hhmm(int minutes) => '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
    '${(minutes % 60).toString().padLeft(2, '0')}';
