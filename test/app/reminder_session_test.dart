import 'dart:async';

import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/app/diary_reload.dart';
import 'package:ezhednevnik_v2/src/app/local_diary_operations.dart';
import 'package:ezhednevnik_v2/src/app/reminder_session.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:ezhednevnik_v2/src/features/shift_schedules/shift_schedules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/backup_test_support.dart' show memoryItem, shiftSchedule;
import '../support/memory_items_test_support.dart';
import '../support/provider_test_support.dart';
import '../support/widget_test_harness.dart';

class _Gate extends SecuritySessionController {
  @override
  SecuritySessionState build() => const SecuritySessionState(ready: false);
  void open() => state = const SecuritySessionState();
}

class _Scheduler extends FakeReminderScheduler implements ShiftAlarmScheduler {
  final shifts = <String>[];
  int seriesLoads = 0;
  var loaded = Completer<void>();

  @override
  Future<void> reconcileShiftAlarms(List<ShiftSchedule> schedules,
      {bool force = false}) async {
    shifts.addAll(schedules.map((s) => s.id));
  }

  @override
  Future<void> reconcileRecurring(List<MemoryItem> items) async {
    seriesLoads++;
    if (!loaded.isCompleted) loaded.complete();
  }
}

void main() {
  useTestEnvironment();
  test(
      'закрытый дневник не стирает звонки, замена без календаря обновляет все три источника',
      () async {
    final gate = _Gate();
    final scheduler = _Scheduler();
    final now = DateTime(2026, 12, 31);
    final records = FakeMemoryRepository([memoryItem('до', now)]);
    final shifts = [shiftSchedule('завод', now).copyWith(updatedAt: now)];
    final container = testContainer(
      memories: records,
      reminders: scheduler,
      overrides: [
        securitySessionProvider.overrideWith(() => gate),
        shiftScheduleRepositoryProvider
            .overrideWithValue(FakeShiftScheduleRepository(shifts)),
      ],
    );
    container.listen(reminderSessionProvider, (_, next) {});
    await container.pump();
    expect(scheduler.shifts, isEmpty);
    expect(scheduler.seriesLoads, 0);
    expect(scheduler.reconciled, isEmpty);
    gate.open();
    await container.pump();
    await scheduler.loaded.future.timeout(const Duration(seconds: 3));
    expect(scheduler.shifts, ['завод']);
    expect(scheduler.seriesLoads, 1);
    scheduler.loaded = Completer<void>();
    expect(scheduler.reconciled, ['до']);

    await container
        .read(localDiaryOperationsProvider.notifier)
        .exclusive(() async {
      await container.pump();
      records.items = [memoryItem('после', now)];
      shifts[0] = shiftSchedule('больница', now).copyWith(updatedAt: now);
      reloadDiary(container);
      await container.pump();
      expect(scheduler.shifts, ['завод']);
    });
    await container.pump();
    await scheduler.loaded.future.timeout(const Duration(seconds: 3));
    expect(scheduler.shifts, ['завод', 'больница']);
    expect(scheduler.seriesLoads, 2);
    expect(scheduler.reconciled, ['после']);
  });
}
