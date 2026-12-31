import 'package:ez_domain/ez_domain.dart';

/// Что именно синхронизируется и как это читать и записывать.
///
/// Контроллер синхронизации не знает ни про репозитории, ни про контроллеры
/// приложения: он получает набор функций. Виды данных, которых нет в сборке,
/// заменяются пустыми — тогда синхронизация просто их не касается.
class SyncDataSources {
  SyncDataSources({
    required this.readMemoryItems,
    required Future<void> Function(List<MemoryItem>) replaceMemoryItems,
    Future<void> Function(List<MemoryItem>, List<MemoryItem>)? mergeMemoryItems,
    Future<List<ShiftSchedule>> Function()? readShiftSchedules,
    Future<void> Function(List<ShiftSchedule>)? replaceShiftSchedules,
    Future<void> Function(List<ShiftSchedule>, List<ShiftSchedule>)?
        mergeShiftSchedules,
    Future<List<AccountItem>> Function()? readAccounts,
    Future<void> Function(List<AccountItem>)? replaceAccounts,
    Future<void> Function(List<AccountItem>, List<AccountItem>)? mergeAccounts,
    Future<List<RecurrenceSeries>> Function()? readRecurrenceSeries,
    Future<void> Function(List<RecurrenceSeries>)? replaceRecurrenceSeries,
    Future<void> Function(List<RecurrenceSeries>, List<RecurrenceSeries>)?
        mergeRecurrenceSeries,
    Future<List<RecurrenceOccurrenceException>> Function()?
        readRecurrenceExceptions,
    Future<void> Function(List<RecurrenceOccurrenceException>)?
        replaceRecurrenceExceptions,
    Future<void> Function(
      List<RecurrenceOccurrenceException>,
      List<RecurrenceOccurrenceException>,
    )? mergeRecurrenceExceptions,
    Future<List<FinanceEntry>> Function()? readFinanceEntries,
    Future<void> Function(List<FinanceEntry>)? replaceFinanceEntries,
    Future<void> Function(List<FinanceEntry>, List<FinanceEntry>)?
        mergeFinanceEntries,
    Future<List<SavedToolCalculation>> Function()? readToolCalculations,
    Future<void> Function(List<SavedToolCalculation>)? replaceToolCalculations,
    Future<void> Function(
      List<SavedToolCalculation>,
      List<SavedToolCalculation>,
    )? mergeToolCalculations,
    Future<List<ShoppingList>> Function()? readShoppingLists,
    Future<void> Function(List<ShoppingList>, List<ShoppingList>)?
        mergeShoppingLists,
    Future<List<ShoppingHiddenTemplate>> Function()?
        readShoppingHiddenTemplates,
    Future<void> Function(
      List<ShoppingHiddenTemplate>,
      List<ShoppingHiddenTemplate>,
    )? mergeShoppingHiddenTemplates,
    Future<List<FinanceBudget>> Function()? readFinanceBudgets,
    Future<void> Function(List<FinanceBudget>, List<FinanceBudget>)?
        mergeFinanceBudgets,
  })  :
        // Слияние знает, с чем сравнивать, а замена — нет. Там, где слияния не
        // дали, приходящее просто заменяет то, что лежало.
        mergeMemoryItems =
            mergeMemoryItems ?? ((items, _) => replaceMemoryItems(items)),
        readShiftSchedules = readShiftSchedules ?? _noShiftSchedules,
        mergeShiftSchedules = mergeShiftSchedules ??
            ((items, _) =>
                (replaceShiftSchedules ?? _ignoreShiftSchedules)(items)),
        readAccounts = readAccounts ?? _noAccounts,
        mergeAccounts = mergeAccounts ??
            ((items, _) => (replaceAccounts ?? _ignoreAccounts)(items)),
        readRecurrenceSeries = readRecurrenceSeries ?? _noRecurrenceSeries,
        mergeRecurrenceSeries = mergeRecurrenceSeries ??
            ((items, _) =>
                (replaceRecurrenceSeries ?? _ignoreRecurrenceSeries)(items)),
        readRecurrenceExceptions =
            readRecurrenceExceptions ?? _noRecurrenceExceptions,
        mergeRecurrenceExceptions = mergeRecurrenceExceptions ??
            ((items, _) =>
                (replaceRecurrenceExceptions ?? _ignoreRecurrenceExceptions)(
                  items,
                )),
        readFinanceEntries = readFinanceEntries ?? _noFinanceEntries,
        mergeFinanceEntries = mergeFinanceEntries ??
            ((entries, _) =>
                (replaceFinanceEntries ?? _ignoreFinanceEntries)(entries)),
        readToolCalculations = readToolCalculations ?? _noToolCalculations,
        mergeToolCalculations = mergeToolCalculations ??
            ((items, _) =>
                (replaceToolCalculations ?? _ignoreToolCalculations)(items)),
        readShoppingLists = readShoppingLists ?? _noShoppingLists,
        mergeShoppingLists = mergeShoppingLists ?? _ignoreShoppingLists,
        readShoppingHiddenTemplates =
            readShoppingHiddenTemplates ?? _noHiddenTemplates,
        mergeShoppingHiddenTemplates =
            mergeShoppingHiddenTemplates ?? _ignoreHiddenTemplates,
        readFinanceBudgets = readFinanceBudgets ?? _noFinanceBudgets,
        mergeFinanceBudgets = mergeFinanceBudgets ?? _ignoreFinanceBudgets;

  final Future<List<MemoryItem>> Function() readMemoryItems;
  final Future<void> Function(List<MemoryItem>, List<MemoryItem>)
      mergeMemoryItems;
  final Future<List<ShiftSchedule>> Function() readShiftSchedules;
  final Future<void> Function(List<ShiftSchedule>, List<ShiftSchedule>)
      mergeShiftSchedules;
  final Future<List<AccountItem>> Function() readAccounts;
  final Future<void> Function(List<AccountItem>, List<AccountItem>)
      mergeAccounts;
  final Future<List<RecurrenceSeries>> Function() readRecurrenceSeries;
  final Future<void> Function(List<RecurrenceSeries>, List<RecurrenceSeries>)
      mergeRecurrenceSeries;
  final Future<List<RecurrenceOccurrenceException>> Function()
      readRecurrenceExceptions;
  final Future<void> Function(
    List<RecurrenceOccurrenceException>,
    List<RecurrenceOccurrenceException>,
  ) mergeRecurrenceExceptions;
  final Future<List<FinanceEntry>> Function() readFinanceEntries;
  final Future<void> Function(List<FinanceEntry>, List<FinanceEntry>)
      mergeFinanceEntries;
  final Future<List<SavedToolCalculation>> Function() readToolCalculations;
  final Future<void> Function(
    List<SavedToolCalculation>,
    List<SavedToolCalculation>,
  ) mergeToolCalculations;
  final Future<List<ShoppingList>> Function() readShoppingLists;
  final Future<void> Function(List<ShoppingList>, List<ShoppingList>)
      mergeShoppingLists;
  final Future<List<ShoppingHiddenTemplate>> Function()
      readShoppingHiddenTemplates;
  final Future<void> Function(
    List<ShoppingHiddenTemplate>,
    List<ShoppingHiddenTemplate>,
  ) mergeShoppingHiddenTemplates;
  final Future<List<FinanceBudget>> Function() readFinanceBudgets;
  final Future<void> Function(List<FinanceBudget>, List<FinanceBudget>)
      mergeFinanceBudgets;
}

Future<List<ShiftSchedule>> _noShiftSchedules() async => const [];

Future<void> _ignoreShiftSchedules(List<ShiftSchedule> _) async {}

Future<List<AccountItem>> _noAccounts() async => const [];

Future<void> _ignoreAccounts(List<AccountItem> _) async {}

Future<List<RecurrenceSeries>> _noRecurrenceSeries() async => const [];

Future<void> _ignoreRecurrenceSeries(List<RecurrenceSeries> _) async {}

Future<List<RecurrenceOccurrenceException>> _noRecurrenceExceptions() async =>
    const [];

Future<void> _ignoreRecurrenceExceptions(
  List<RecurrenceOccurrenceException> _,
) async {}

Future<List<FinanceEntry>> _noFinanceEntries() async => const [];

Future<void> _ignoreFinanceEntries(List<FinanceEntry> _) async {}

Future<List<SavedToolCalculation>> _noToolCalculations() async => const [];

Future<void> _ignoreToolCalculations(List<SavedToolCalculation> _) async {}

Future<List<ShoppingList>> _noShoppingLists() async => const [];

Future<void> _ignoreShoppingLists(
  List<ShoppingList> _,
  List<ShoppingList> __,
) async {}

Future<List<ShoppingHiddenTemplate>> _noHiddenTemplates() async => const [];

Future<void> _ignoreHiddenTemplates(
  List<ShoppingHiddenTemplate> _,
  List<ShoppingHiddenTemplate> __,
) async {}

Future<List<FinanceBudget>> _noFinanceBudgets() async => const [];

Future<void> _ignoreFinanceBudgets(
  List<FinanceBudget> _,
  List<FinanceBudget> __,
) async {}
