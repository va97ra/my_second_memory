import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/memory_items/memory_items.dart';
import '../features/recurrence/recurrence.dart';
import '../features/security/security.dart';
import '../features/shift_schedules/shift_schedules.dart';
import '../shared/state/notification_providers.dart';
import 'local_diary_operations.dart';

/// После восстановления на экране настроек календарь может ни разу не
/// открыться. Удерживаем загрузку всех трёх источников, пока дневник доступен.
/// Сверкой занимаются сами контроллеры только после успешного чтения.
final reminderSessionProvider = Provider<void>((ref) {
  if (!ref.watch(notificationServiceProvider).isSupported ||
      !ref.watch(securitySessionProvider.select((s) => s.canReadData)) ||
      ref.watch(localDiaryOperationsProvider)) {
    return;
  }
  ref.watch(memoryItemsLoadProvider);
  ref.watch(recurrenceLoadProvider);
  ref.watch(shiftSchedulesLoadProvider);
});
