import 'package:ez_domain/ez_domain.dart';

/// Изменения одного источника. Платформа принимает всю пачку за один вызов.
/// Время записей — сохранённый момент, у смены дополнительно задано местное
/// время, которое остаётся прежним при смене часового пояса.
class ReminderBatch {
  ReminderBatch(this.source);

  static const shifts = 'shift_alarm';

  final String source;
  final remove = <int>[];
  final put = <Map<String, Object>>[];

  Map<String, Object> toMap() => {
        'source': source,
        'remove': remove,
        'put': put,
      };

  factory ReminderBatch.memories(
      String source, List<MemoryItem> items, List<PendingReminder> pending,
      {DateTime? now}) {
    final plan = planReminders(
      source: source,
      items: items,
      pending: pending,
      now: now,
    );
    return ReminderBatch(source)
      ..remove.addAll(plan.cancel)
      ..put.addAll(plan.schedule.map(_memory));
  }

  factory ReminderBatch.change(MemoryItem item, {DateTime? now}) {
    final batch = ReminderBatch(ReminderSource.of(item));
    if (wantsReminder(item, now: now)) {
      batch.put.add(_memory(item));
    } else {
      batch.remove.add(stableNotificationId(item.id));
    }
    return batch;
  }

  static Map<String, Object> _memory(MemoryItem item) {
    final body = item.plainBody.trim();
    final uri = item.reminderSoundUri?.trim() ?? '';
    return {
      'id': stableNotificationId(item.id),
      'itemId': item.id,
      'at': item.remindAt!.millisecondsSinceEpoch,
      'title': _limited(item.title, 160),
      'body': body == item.title ? '' : _limited(body, 512),
      'alarm': uri.isNotEmpty,
      'channel': uri.isEmpty
          ? 'memory_reminders_plain_v1'
          : 'memory_reminders_${stableNotificationId(uri)}_v1',
      if (uri.isNotEmpty) 'uri': uri,
      'soundName': _limited(item.reminderSoundName ?? '', 80),
      'fingerprint': reminderFingerprint(item),
    };
  }

  factory ReminderBatch.duties(
      List<ShiftSchedule> schedules, List<PendingReminder> pending,
      {required DateTime now, bool force = false}) {
    final batch = ReminderBatch(shifts);
    final old = {
      for (final record in pending)
        if (record.source == shifts) record.notificationId: record,
    };
    final checkRinging = old.values.any((r) => r.triggered);
    final from = checkRinging
        ? DateTime(now.year, now.month, now.day - 1)
            .subtract(const Duration(microseconds: 1))
        : now;
    for (final schedule in schedules) {
      for (var slot = 0; slot < schedule.alarms.length; slot++) {
        final alarm = schedule.alarms[slot];
        if (!alarm.isEnabled || !schedule.isEnabled) continue;
        // Вчерашний сигнал может звучать или быть отложен за полночь.
        // Восстановить его разрешено только из действующего расписания.
        final times = shiftAlarmTimes(schedule, alarm, slot,
            now: from,
            horizonDays: shiftAlarmHorizonDays + (checkRinging ? 2 : 0));
        for (final at in times) {
          final id = stableNotificationId('shift:${schedule.id}:$slot:'
              '${at.year}-${at.month}-${at.day}');
          final fingerprint = stableNotificationId([
            at.toIso8601String(),
            schedule.organizationName,
            alarm.soundUri ?? '',
            alarm.soundName ?? '',
          ].join('\u0000'));
          final current = old[id];
          final same = current?.matches(fingerprint, at) ?? false;
          if (same && current!.triggered) {
            old.remove(id);
            continue;
          }
          if (!at.isAfter(now)) continue;
          old.remove(id);
          if (!force && same) continue;
          batch.put.add({
            'id': id,
            'at': at.millisecondsSinceEpoch,
            'local': at.toIso8601String(),
            'alarm': true,
            'title': _limited(schedule.organizationName, 160),
            'scheduleId': schedule.id,
            'slot': slot,
            'channel':
                'shift_alarms_${stableNotificationId(alarm.soundUri ?? 'content://settings/system/alarm_alert')}_v1',
            if (alarm.soundUri != null) 'uri': alarm.soundUri!,
            'soundName': _limited(alarm.soundName ?? '', 80),
            'fingerprint': fingerprint,
          });
        }
      }
    }
    batch.remove.addAll(old.keys);
    return batch;
  }

  static String _limited(String value, int limit) {
    if (value.length <= limit) return value;
    final last = value.codeUnitAt(limit - 1);
    return '${value.substring(0, last >= 0xd800 && last <= 0xdbff ? limit - 1 : limit)}…';
  }
}
