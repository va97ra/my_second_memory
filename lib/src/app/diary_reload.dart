import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/accounts/accounts.dart';
import '../features/finance/finance.dart';
import '../features/memory_items/memory_items.dart';
import '../features/recurrence/recurrence.dart';
import '../features/shift_schedules/shift_schedules.dart';
import '../features/shopping/shopping.dart';
import '../features/tool_data/tool_data.dart';

/// После замены данных контроллеры и их признаки загрузки устаревают
/// одновременно. Владелец операции обновляет их и без открытого экрана.
void reloadDiary(ProviderContainer container, {bool reopen = false}) {
  if (reopen) {
    container.invalidate(memoryRepositoryProvider);
    container.invalidate(shiftScheduleRepositoryProvider);
    container.invalidate(accountRepositoryProvider);
    container.invalidate(shoppingListRepositoryProvider);
    container.invalidate(shoppingHiddenTemplateRepositoryProvider);
    container.invalidate(recurrenceRepositoryProvider);
    container.invalidate(recurrenceExceptionRepositoryProvider);
    container.invalidate(financeRepositoryProvider);
    container.invalidate(financeBudgetRepositoryProvider);
    container.invalidate(toolDataRepositoryProvider);
  }
  container.invalidate(memoryItemsControllerProvider);
  container.invalidate(shiftSchedulesControllerProvider);
  container.invalidate(accountsControllerProvider);
  container.invalidate(shoppingListsControllerProvider);
  container.invalidate(shoppingHiddenTemplatesControllerProvider);
  container.invalidate(recurrenceExceptionControllerProvider);
  container.invalidate(recurrenceSeriesControllerProvider);
  container.invalidate(financeControllerProvider);
  container.invalidate(financeBudgetsControllerProvider);
  container.invalidate(toolDataControllerProvider);
  container.invalidate(memoryItemsLoadProvider);
  container.invalidate(accountsLoadProvider);
  container.invalidate(shoppingListsLoadProvider);
  container.invalidate(shiftSchedulesLoadProvider);
  container.invalidate(recurrenceLoadProvider);
  container.invalidate(financeEntriesLoadProvider);
  container.invalidate(financeBudgetsLoadProvider);
}
