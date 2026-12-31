import 'package:ez_data/ez_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/security/security.dart';
import 'error_journal_provider.dart';

/// Планировщик напоминаний живёт столько же, сколько корневой контейнер, и
/// закрывается вместе с ним.
final notificationServiceProvider = Provider<ReminderScheduler>((ref) {
  final journal = ref.watch(errorJournalProvider);
  final service = NotificationService(
    canReadDiary: () =>
        ref.mounted && ref.read(securitySessionProvider).canReadData,
    onFailure: (error, stack) =>
        journal?.capture(ErrorArea.notifications, error, stack),
  );
  ref.onDispose(service.dispose);
  return service;
});

/// Будильники смен умеет ставить не всякая платформа: там, где нельзя,
/// подставляется молчаливая заглушка вместо отказа приложения.
final shiftAlarmSchedulerProvider = Provider<ShiftAlarmScheduler>((ref) {
  final scheduler = ref.watch(notificationServiceProvider);
  return scheduler is ShiftAlarmScheduler
      ? scheduler as ShiftAlarmScheduler
      : const NoopShiftAlarmScheduler();
});

final reminderAccessProvider = Provider<ReminderAccess?>((ref) {
  final scheduler = ref.watch(notificationServiceProvider);
  return scheduler.isSupported && scheduler is ReminderAccess
      ? scheduler as ReminderAccess
      : null;
});
