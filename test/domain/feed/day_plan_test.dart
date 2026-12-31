import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 30, 14, 20);
  final today = DateTime(2026, 12, 30);

  MemoryItem item(
    String id, {
    int? at,
    DateTime? day,
    MemoryStatus status = MemoryStatus.active,
  }) =>
      MemoryItem(
        id: id,
        type: MemoryType.task,
        title: id,
        memoryDate: day ?? today,
        timeMinutes: at,
        createdAt: today,
        updatedAt: today,
      ).copyWith(status: status);

  test('ближайшее — то, чьё время ещё не прошло', () {
    final plan = DayPlan.of([
      item('вечером', at: 19 * 60),
      item('утром', at: 9 * 60),
      item('сейчас', at: 14 * 60 + 20),
    ], now: now);
    expect(plan.next?.id, 'сейчас');
    expect(plan.afterNext?.id, 'вечером');
  });

  test(
      'дело без времени важнее просроченного, и «потом» просроченным не бывает',
      () {
    final plan = DayPlan.of([
      item('просрочено', at: 9 * 60),
      item('когда-нибудь сегодня'),
    ], now: now);
    expect(plan.next?.id, 'когда-нибудь сегодня');
    expect(plan.afterNext, isNull);
  });

  test('когда прошло всё, дела идут по часам', () {
    final plan = DayPlan.of([
      item('в десять', at: 10 * 60),
      item('в девять', at: 9 * 60),
    ], now: now);
    expect(plan.next?.id, 'в девять');
    expect(plan.afterNext?.id, 'в десять');
  });

  test('сделанное считается, но вперёд не зовёт', () {
    final plan = DayPlan.of([
      item('зарядка', status: MemoryStatus.done),
      item('встреча', at: 18 * 60),
    ], now: now);
    expect(plan.total, 2);
    expect(plan.done, 1);
    expect(plan.left, 1);
    expect(plan.share, 0.5);
    expect(plan.next?.id, 'встреча');
    expect(plan.afterNext, isNull);
  });

  test('пустой день ничего не делит на ноль', () {
    final plan = DayPlan.of(const [], now: now);
    expect(plan.share, 0);
    expect(plan.next, isNull);
  });
}
