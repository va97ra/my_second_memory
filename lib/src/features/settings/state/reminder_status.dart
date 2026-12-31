import 'package:ez_data/ez_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_diary_operations.dart';
import '../../../shared/state/clock_provider.dart';
import '../../../shared/state/notification_providers.dart';
import '../../memory_items/memory_items.dart';
import '../../recurrence/recurrence.dart';
import '../../security/security.dart';
import '../../shift_schedules/shift_schedules.dart';

/// Только после успешного чтения всех источников можно сверить расписание.
/// При ошибке оставляем очередь Android на месте и показываем повтор.
final reminderScheduleCheckProvider =
    FutureProvider.autoDispose<void>((ref) async {
  final scheduler = ref.watch(notificationServiceProvider);
  if (!scheduler.isSupported ||
      !ref.watch(securitySessionProvider.select((s) => s.canReadData)) ||
      ref.watch(localDiaryOperationsProvider)) {
    return;
  }
  final shifts = ref.watch(shiftAlarmSchedulerProvider);
  await Future.wait([
    ref.watch(memoryItemsLoadProvider.future),
    ref.watch(shiftSchedulesLoadProvider.future),
    ref.watch(recurrenceLoadProvider.future),
  ]);
  if (!ref.mounted) return;
  await Future.wait([
    scheduler.reconcile(ref.read(memoryItemsControllerProvider)),
    ref.read(recurrenceSeriesControllerProvider.notifier).syncReminders(),
    shifts.reconcileShiftAlarms(ref.read(shiftSchedulesControllerProvider)),
  ]);
}, retry: (_, __) => null);

final reminderStatusProvider =
    FutureProvider.autoDispose<ReminderStatus?>((ref) async {
  final access = ref.watch(reminderAccessProvider);
  if (access == null) return null;
  ref.watch(minuteProvider);
  await ref.watch(reminderScheduleCheckProvider.future);
  if (!ref.mounted) return null;
  return access.check();
}, retry: (_, __) => null);
