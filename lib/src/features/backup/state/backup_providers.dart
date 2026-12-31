import 'package:ez_data/ez_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/diary_reload.dart';
import '../../../app/local_storage_scope_provider.dart';

import '../../accounts/accounts.dart';
import '../../memory_items/memory_items.dart';
import '../../recurrence/recurrence.dart';
import '../../security/security.dart';
import '../../shift_schedules/shift_schedules.dart';
import '../../shopping/shopping.dart';
import '../../finance/finance.dart';
import '../../tool_data/tool_data.dart';

/// Резервная копия собирается из тех же репозиториев, с которыми работает
/// приложение, поэтому она видит ровно те данные, что человек видит на экране.
final backupServiceProvider = Provider<BackupService>((ref) {
  final session = ref.watch(securitySessionProvider);
  if (!session.canReadData || (session.hasPin && session.cipher == null)) {
    throw StateError('Unlock the diary first');
  }
  final container = ref.container;
  final storage = ref.watch(localStorageScopeProvider);
  final transaction =
      session.hasPin ? storage.secureEntityBackend?.transaction : null;
  return BackupService(
    protectedRepositories: session.hasPin
        ? ref.watch(securityDataMigrationServiceProvider).protectedRepositories
        : null,
    onDataChanged: () {
      if (ref.mounted) reloadDiary(container);
    },
    mediaCipher: session.cipher,
    transaction: transaction,
    journal: transaction == null ? storage.restoreJournal : null,
    onRollbackFailed: () {
      if (ref.mounted) {
        ref.read(securitySessionProvider.notifier).requireRecovery();
      }
    },
    memoryRepository: ref.watch(memoryRepositoryProvider),
    shiftScheduleRepository: ref.watch(shiftScheduleRepositoryProvider),
    accountRepository: ref.watch(accountRepositoryProvider),
    recurrenceRepository: ref.watch(recurrenceRepositoryProvider),
    recurrenceExceptionRepository:
        ref.watch(recurrenceExceptionRepositoryProvider),
    financeRepository: ref.watch(financeRepositoryProvider),
    financeBudgetRepository: ref.watch(financeBudgetRepositoryProvider),
    toolDataRepository: ref.watch(toolDataRepositoryProvider),
    shoppingListRepository: ref.watch(shoppingListRepositoryProvider),
    shoppingHiddenTemplateRepository:
        ref.watch(shoppingHiddenTemplateRepositoryProvider),
  );
});
