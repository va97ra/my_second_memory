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
    this.atRestCipher,
    this.snapshot,
  });

  final SyncRemoteStore remote;
  final SyncTombstoneStore tombstones;
  final SyncDataSources data;

  /// Ключ местного шифрования вложений на диске: он свой у каждого устройства
  /// и не тот, которым шифруется облако. Null — PIN не задан.
  final AppCipher? Function()? atRestCipher;

  /// Облако, прочитанное прошлыми прогонами, см. [CloudSnapshot].
  final CloudSnapshot? snapshot;

  Future<SyncRunResult> run(AppCipher cipher) async {
    // Всё читается до слияния: движку нужно и то, что лежит сейчас, и то, что
    // лежало до его правок, — иначе он не отличит чужое изменение от своего.
    final memoryItems = await data.readMemoryItems();
    final shiftSchedules = await data.readShiftSchedules();
    final accounts = await data.readAccounts();
    final recurrenceSeries = await data.readRecurrenceSeries();
    final recurrenceExceptions = await data.readRecurrenceExceptions();
    final financeEntries = await data.readFinanceEntries();
    final toolCalculations = await data.readToolCalculations();
    final shoppingLists = await data.readShoppingLists();
    final hiddenTemplates = await data.readShoppingHiddenTemplates();

    return AppSyncEngine(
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
              atRest: atRestCipher?.call(),
            ),
    ).synchronize(
      memoryItems: memoryItems,
      replaceMemoryItems: (items) => data.mergeMemoryItems(items, memoryItems),
      shiftSchedules: shiftSchedules,
      replaceShiftSchedules: (items) =>
          data.mergeShiftSchedules(items, shiftSchedules),
      accounts: accounts,
      replaceAccounts: (items) => data.mergeAccounts(items, accounts),
      recurrenceSeries: recurrenceSeries,
      replaceRecurrenceSeries: (items) =>
          data.mergeRecurrenceSeries(items, recurrenceSeries),
      recurrenceExceptions: recurrenceExceptions,
      replaceRecurrenceExceptions: (items) =>
          data.mergeRecurrenceExceptions(items, recurrenceExceptions),
      financeEntries: financeEntries,
      replaceFinanceEntries: (entries) =>
          data.mergeFinanceEntries(entries, financeEntries),
      toolCalculations: toolCalculations,
      replaceToolCalculations: (items) =>
          data.mergeToolCalculations(items, toolCalculations),
      shoppingLists: shoppingLists,
      replaceShoppingLists: (items) =>
          data.mergeShoppingLists(items, shoppingLists),
      shoppingHiddenTemplates: hiddenTemplates,
      replaceShoppingHiddenTemplates: (items) =>
          data.mergeShoppingHiddenTemplates(items, hiddenTemplates),
    );
  }
}
