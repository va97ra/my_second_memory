import '../accounts/account_repository.dart';
import '../finance/finance_budget_repository.dart';
import '../finance/finance_repository.dart';
import 'package:ez_domain/ez_domain.dart';
import '../memory/memory_repository.dart';
import '../recurrence/recurrence_repository.dart';
import '../recurrence/recurrence_exception_repository.dart';
import '../shifts/shift_schedule_repository.dart';
import '../shopping/shopping_hidden_template_repository.dart';
import '../shopping/shopping_list_repository.dart';
import '../tools/tool_data_repository.dart';
import '../backup/backup_restore_data.dart';

/// Чтение и проверяемая замена всех разделов дневника.
/// Используется и архивом, и при переключении защиты на устройстве.
class DiaryRepositories {
  const DiaryRepositories({
    required this.memoryRepository,
    required this.shiftScheduleRepository,
    required this.accountRepository,
    this.recurrenceRepository,
    this.recurrenceExceptionRepository,
    this.financeRepository,
    this.toolDataRepository,
    this.shoppingListRepository,
    this.shoppingHiddenTemplateRepository,
    this.financeBudgetRepository,
  });

  final MemoryRepository memoryRepository;
  final ShiftScheduleRepository shiftScheduleRepository;
  final AccountRepository accountRepository;
  final RecurrenceRepository? recurrenceRepository;
  final RecurrenceExceptionRepository? recurrenceExceptionRepository;
  final FinanceRepository? financeRepository;
  final ToolDataRepository? toolDataRepository;
  final ShoppingListRepository? shoppingListRepository;
  final ShoppingHiddenTemplateRepository? shoppingHiddenTemplateRepository;
  final FinanceBudgetRepository? financeBudgetRepository;

  Future<BackupRestoreData> readRecords() async {
    return BackupRestoreData(
      memoryItems: await memoryRepository.loadAll(),
      shiftSchedules: await shiftScheduleRepository.loadSchedules(),
      accounts: await accountRepository.loadAccounts(),
      recurrenceSeries: await recurrenceRepository?.loadAll() ?? const [],
      recurrenceExceptions:
          await recurrenceExceptionRepository?.loadAll() ?? const [],
      financeEntries: await financeRepository?.loadAll() ?? const [],
      toolData: await toolDataRepository?.load() ?? const ToolDataSnapshot(),
      shoppingLists: await shoppingListRepository?.loadLists() ?? const [],
      shoppingHiddenTemplates:
          await shoppingHiddenTemplateRepository?.loadHidden() ?? const [],
      financeBudgets: await financeBudgetRepository?.loadBudgets() ?? const [],
    );
  }

  void checkRepositories(BackupRestoreData data) {
    if (recurrenceRepository == null && data.recurrenceSeries.isNotEmpty) {
      throw StateError('Recurrence repository is unavailable');
    }
    if (recurrenceExceptionRepository == null &&
        data.recurrenceExceptions.isNotEmpty) {
      throw StateError('Recurrence exception repository is unavailable');
    }
    if (financeRepository == null && data.financeEntries.isNotEmpty) {
      throw StateError('Finance repository is unavailable');
    }
    if (toolDataRepository == null && data.toolData.calculations.isNotEmpty) {
      throw StateError('Tool data repository is unavailable');
    }
    if (shoppingListRepository == null && data.shoppingLists.isNotEmpty) {
      throw StateError('Shopping list repository is unavailable');
    }
    if (financeBudgetRepository == null && data.financeBudgets.isNotEmpty) {
      throw StateError('Finance budget repository is unavailable');
    }
    if (shoppingHiddenTemplateRepository == null &&
        data.shoppingHiddenTemplates.isNotEmpty) {
      throw StateError('Shopping templates repository is unavailable');
    }
  }

  Future<void> writeVerified(BackupRestoreData data,
      {bool rollback = false}) async {
    checkRepositories(data);
    final writes = <Future<void>? Function()>[
      () => memoryRepository.replaceAll(data.memoryItems),
      () => shiftScheduleRepository.saveSchedules(data.shiftSchedules),
      () => accountRepository.saveAccounts(data.accounts),
      () =>
          recurrenceExceptionRepository?.replaceAll(data.recurrenceExceptions),
      () => recurrenceRepository?.replaceAll(data.recurrenceSeries),
      () => financeRepository?.replaceAll(data.financeEntries),
      () => toolDataRepository?.replaceAll(data.toolData),
      () => shoppingListRepository?.saveLists(data.shoppingLists),
      () => shoppingHiddenTemplateRepository
          ?.saveHidden(data.shoppingHiddenTemplates),
      () => financeBudgetRepository?.saveBudgets(data.financeBudgets),
    ];
    // Возвращаем разделы в обратном порядке. Если на месте большого
    // раздела уже вырос следующий, сперва освобождаем занятое им место.
    for (final write in rollback ? writes.reversed : writes) {
      await write();
    }
    if (!(await readRecords()).hasSameRecords(data)) {
      throw StateError('Diary verification failed');
    }
  }
}
