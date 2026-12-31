import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ezhednevnik_v2/src/features/calendar/ui/widgets/day_timeline_geometry.dart';

MemoryItem _item(String id, int? start, [int? end]) {
  final date = DateTime(2026, 9, 2);
  return MemoryItem(
    id: id,
    type: MemoryType.task,
    title: id,
    memoryDate: date,
    createdAt: date,
    updatedAt: date,
    timeMinutes: start,
    endMinutes: end,
  );
}

void main() {
  test('a tap snaps to the quarter of an hour', () {
    expect(dayTimelineMinutesAt(dayTimelineOffsetOf(9 * 60 + 37)), 9 * 60 + 30);
    expect(dayTimelineMinutesAt(dayTimelineOffsetOf(9 * 60 + 38)), 9 * 60 + 45);
  });

  test('полоса даты не добавляет минут, шкала продолжается на следующий день',
      () {
    expect(dayTimelineMinutesAt(-40), 0);
    expect(dayTimelineMinutesAt(dayTimelineDayHeight + 20), 1440);
    expect(dayTimelineMinutesAt(dayTimelineNextTop + dayTimelineHourHeight * 2),
        1560);
    expect(dayTimelineMinutesAt(dayTimelineHeight + 1), 2880);
  });

  test('a record without an end still takes the smallest block', () {
    expect(
      dayTimelineEndOf(DayTimelineRecord(_item('point', 9 * 60))),
      9 * 60 + 15,
    );
  });

  test('a record without a time is not on the scale at all', () {
    expect(layOutDayTimeline([_item('undated', null)]), isEmpty);
  });

  test('у полуночи видна вся табличка без сдвига времени записи', () {
    const midnight = Duration.minutesPerDay;
    for (final start in [1425, 1426, 1435, 1439]) {
      final item = _item('late', start);
      final block = layOutDayTimeline([item]).single;
      expect((block.start, block.end), (start, midnight));
      expect(block.height, closeTo(dayTimelineOffsetOf(15), 0.001));
      expect(block.top + block.height, dayTimelineOffsetOf(midnight));
      expect(item.endMinutes, isNull);
    }
  });

  test('короткие записи и покупки сохраняют границы и видны каскадом', () {
    final late = _item('late', 1435, 1439);
    final blocks = layOutDayTimeline([
      _item('early', 0, 10),
      _item('before', 1410, 1430),
      late,
    ], shopping: [
      ShoppingList(
        id: 'shop',
        startMinutes: 1435,
        createdAt: late.createdAt,
        updatedAt: late.updatedAt,
      ),
    ]);
    expect(blocks.map((block) => (block.start, block.end)), [
      (0, 10),
      (1410, 1430),
      (1435, 1440),
      (1435, 1439),
    ]);
    expect(blocks.map((block) => block.depth), [0, 0, 1, 2]);
    expect(blocks.first.top, 0);
    expect(blocks.first.height, dayTimelineOffsetOf(15));
    expect(blocks.last.height, closeTo(dayTimelineOffsetOf(15), 0.001));
    expect(blocks.last.subject.id, 'late');
  });

  test('флажки короткой записи не прыгают при касании у границ дня', () {
    for (final (start, end) in [(0, 10), (1435, 1439), (1439, 1440)]) {
      expect(dayTimelineDraggedStart(start, 0, end: end), start);
      expect(dayTimelineDraggedEnd(end, 0, start: start), end);
      expect(dayTimelineDraggedStart(start, -2000, end: end), 0);
      expect(dayTimelineDraggedEnd(end, 2000, start: start), start + 1440);
      expect(dayTimelineDraggedStart(start, 2000, end: end), start);
      expect(dayTimelineDraggedEnd(end, -2000, start: start), end);
    }
  });

  test('a shift keeps the day inside it and the day lies on top', () {
    final blocks = layOutDayTimeline([
      _item('task', 12 * 60, 13 * 60),
      _item('shift', 6 * 60, 18 * 60),
    ]);

    expect(blocks.map((block) => block.subject.id), ['shift', 'task']);
    expect(blocks.first.depth, 0);
    expect(blocks.last.depth, 1);
    expect(blocks.last.indent, dayTimelineCascadeIndent);
  });

  test('two records at one hour cascade, they do not share the width', () {
    final blocks = layOutDayTimeline([
      _item('outer', 10 * 60, 14 * 60),
      _item('middle', 11 * 60, 13 * 60),
      _item('inner', 12 * 60, 12 * 60 + 30),
    ]);

    expect(blocks.map((block) => block.depth), [0, 1, 2]);
  });

  test('records that do not touch stay on the paper itself', () {
    final blocks = layOutDayTimeline([
      _item('morning', 9 * 60, 10 * 60),
      _item('evening', 18 * 60, 19 * 60),
    ]);

    expect(blocks.every((block) => block.depth == 0), isTrue);
  });

  test('the taller block is measured by its own hours', () {
    final block = layOutDayTimeline([_item('shift', 6 * 60, 18 * 60)]).single;

    expect(block.top, dayTimelineHourHeight * 6);
    expect(block.height, dayTimelineHourHeight * 12);
  });

  test('a shopping trip shares the hours with the records around it', () {
    final date = DateTime(2026, 9, 2);
    final blocks = layOutDayTimeline(
      [_item('shift', 6 * 60, 18 * 60)],
      shopping: [
        ShoppingList(
          id: 'groceries',
          plannedOn: date,
          startMinutes: 9 * 60,
          endMinutes: 11 * 60,
          createdAt: date,
          updatedAt: date,
        ),
        ShoppingList(
          id: 'no-time',
          plannedOn: date,
          createdAt: date,
          updatedAt: date,
        ),
      ],
    );

    expect(blocks.map((block) => block.subject.id), [
      'shift',
      'shopping:groceries',
    ]);
    expect(blocks.last.depth, 1);
    expect(blocks.last.height, dayTimelineHourHeight * 2);
  });
}
