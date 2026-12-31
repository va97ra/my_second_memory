import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/foundation.dart';

import 'sync_data_sources.dart';

/// Один прогон синхронизации.
///
/// Читает всё, что синхронизируется, отдаёт это движку и записывает
/// пришедшее обратно. Ни о состоянии экрана, ни о том, когда прогон
/// запускается, здесь не знают.
class SyncRunner {
  const SyncRunner({
    required this.remote,
    required this.tombstones,
    required this.data,
    required this.atRestCipher,
    required this.checkSession,
    this.snapshot,
  });

  final SyncRemoteStore remote;
  final SyncTombstoneStore tombstones;
  final SyncDataSources data;

  /// Ключ местного шифрования вложений на диске: он свой у каждого устройства
  /// и не тот, которым шифруется облако. Null — PIN не задан.
  final AppCipher? atRestCipher;
  final void Function() checkSession;

  /// Облако, прочитанное прошлыми прогонами, см. [CloudSnapshot].
  final CloudSnapshot? snapshot;

  Future<SyncRunResult> run(AppCipher cipher) async {
    Future<List<T>> read<T>(Future<List<T>> Function() load) async {
      checkSession();
      final records = await load();
      checkSession();
      return records;
    }

    Future<void> Function(List<T>) merge<T>(
        List<T> baseline, Future<void> Function(List<T>, List<T>) save) {
      return (items) async {
        checkSession();
        await save(items, baseline);
        checkSession();
      };
    }

    // Всё читается до слияния: движку нужно и то, что лежит сейчас, и то, что
    // лежало до его правок, — иначе он не отличит чужое изменение от своего.
    final memoryItems = await read(data.readMemoryItems);
    final shiftSchedules = await read(data.readShiftSchedules);
    final accounts = await read(data.readAccounts);
    final recurrenceSeries = await read(data.readRecurrenceSeries);
    final recurrenceExceptions = await read(data.readRecurrenceExceptions);
    final financeEntries = await read(data.readFinanceEntries);
    final toolCalculations = await read(data.readToolCalculations);
    final shoppingLists = await read(data.readShoppingLists);
    final hiddenTemplates = await read(data.readShoppingHiddenTemplates);
    final financeBudgets = await read(data.readFinanceBudgets);

    final result = await AppSyncEngine(
      checkSession: checkSession,
      remote: remote,
      cipher: cipher,
      tombstones: tombstones,
      snapshot: snapshot,
      // В вебе отдельных файлов нет: снимок лежит строкой внутри записи и
      // уезжает вместе с ней. Движок вложений там не просто лишний — он
      // счёл бы всё облако ничейным и вычистил бы его.
      media: kIsWeb
          ? null
          : MediaSyncEngine(
              remote: remote,
              storage: MediaStorage(),
              vault: cipher,
              atRest: atRestCipher,
              checkSession: checkSession,
            ),
    ).synchronize(
      memoryItems: memoryItems,
      replaceMemoryItems: merge(memoryItems, data.mergeMemoryItems),
      shiftSchedules: shiftSchedules,
      replaceShiftSchedules: merge(shiftSchedules, data.mergeShiftSchedules),
      accounts: accounts,
      replaceAccounts: merge(accounts, data.mergeAccounts),
      recurrenceSeries: recurrenceSeries,
      replaceRecurrenceSeries:
          merge(recurrenceSeries, data.mergeRecurrenceSeries),
      recurrenceExceptions: recurrenceExceptions,
      replaceRecurrenceExceptions:
          merge(recurrenceExceptions, data.mergeRecurrenceExceptions),
      financeEntries: financeEntries,
      replaceFinanceEntries: merge(financeEntries, data.mergeFinanceEntries),
      toolCalculations: toolCalculations,
      replaceToolCalculations:
          merge(toolCalculations, data.mergeToolCalculations),
      shoppingLists: shoppingLists,
      replaceShoppingLists: merge(shoppingLists, data.mergeShoppingLists),
      shoppingHiddenTemplates: hiddenTemplates,
      replaceShoppingHiddenTemplates:
          merge(hiddenTemplates, data.mergeShoppingHiddenTemplates),
      financeBudgets: financeBudgets,
      replaceFinanceBudgets: merge(financeBudgets, data.mergeFinanceBudgets),
    );
    checkSession();
    return result;
  }
}
