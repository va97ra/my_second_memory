import 'package:ez_data/src/notifications/reminder_batch.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/backup_test_support.dart' show memoryItem;

void main() {
  final today = DateTime(2026, 12, 31, 6);
  final at = DateTime(2026, 12, 31, 7);
  const tone = 'content://media/internal/audio/media/195';
  final duty = ShiftSchedule(
    id: 'work',
    organizationName: 'Дежурство',
    colorValue: 0,
    startDate: DateTime(2026, 12, 30),
    workDays: 1,
    restDays: 3,
    alarms: const [ShiftAlarm(), ShiftAlarm(isEnabled: true, soundUri: tone)],
  );
  final initial = ReminderBatch.duties([duty], [], now: today);
  List<PendingReminder> pending({bool snooze = false}) => [
        for (final row in initial.put)
          PendingReminder(
            source: ReminderBatch.shifts,
            notificationId: row['id'] as int,
            fingerprint: row['fingerprint'] as int,
            triggered: snooze && row['at'] == at.millisecondsSinceEpoch,
          ),
      ];

  test('сохранённое время и фактический звук будильника различаются в плане',
      () {
    final base = memoryItem('i', today).copyWith(remindAt: at);
    expect(ReminderBatch.change(base, now: today).put.single['alarm'], false);
    final alarm = base.copyWith(reminderSoundUri: tone);
    final row = ReminderBatch.change(alarm, now: today).put.single;
    expect(row['at'], at.millisecondsSinceEpoch);
    expect(row['alarm'], true);
    expect(row['uri'], tone);
    expect(row['local'], isNull);
    expect(ReminderBatch.change(alarm, now: at).remove, [row['id']]);
  });

  test('расписание включает следующий год без повторного запуска', () {
    final last =
        DateTime.fromMillisecondsSinceEpoch(initial.put.last['at'] as int);
    expect(last.isAfter(today.add(const Duration(days: 360))), isTrue);
    expect(initial.put.map((row) => row['id']).toSet(),
        hasLength(initial.put.length));
  });

  test('полночь, повторная сверка и смена времени, мелодии или заголовка', () {
    final first = initial.put.first;
    expect(first['at'], at.millisecondsSinceEpoch);
    expect(first['local'], at.toIso8601String());
    expect(first['slot'], 1);
    final unchanged = ReminderBatch.duties([duty], pending(), now: today);
    expect(unchanged.put, isEmpty);
    expect(unchanged.remove, isEmpty);
    for (final changed in [
      duty.copyWith(organizationName: 'Новый цех'),
      duty.copyWith(alarms: [
        const ShiftAlarm(),
        duty.alarms[1].copyWith(timeMinutes: 440)
      ]),
      duty.copyWith(alarms: [
        const ShiftAlarm(),
        duty.alarms[1].copyWith(clearSound: true)
      ]),
    ]) {
      final plan = ReminderBatch.duties([changed], pending(), now: today);
      expect(plan.put.first['id'], first['id']);
      expect(plan.put.first['fingerprint'], isNot(first['fingerprint']));
    }
  });

  test('повторная сверка не отменяет отложенный сигнал, отключение отменяет',
      () {
    final id = initial.put.first['id'];
    final after = at.add(const Duration(minutes: 1));
    final active = ReminderBatch.duties([duty], pending(snooze: true),
        now: after, force: true);
    expect(active.remove, isNot(contains(id)));
    expect(active.put.map((e) => e['id']), isNot(contains(id)));
    final off = ReminderBatch.duties([], pending(snooze: true), now: after);
    expect(off.remove, contains(id));
    expect(off.put, isEmpty);
  });
  test('отложенная смена 1.2.x переживает первый PIN, но не удаление графика',
      () {
    final id = initial.put.first['id'] as int;
    final fromStore = PendingReminder(
      source: ReminderBatch.shifts,
      notificationId: id,
      triggered: true,
      legacyAt: at.millisecondsSinceEpoch,
      fingerprint: -1,
    );
    final now = at.add(const Duration(minutes: 2));
    final active = ReminderBatch.duties([duty], [fromStore], now: now);
    expect(active.remove, isNot(contains(id)));
    expect(active.put.map((e) => e['id']), isNot(contains(id)));
    expect(ReminderBatch.duties([], [fromStore], now: now).remove, [id]);
  });
}
