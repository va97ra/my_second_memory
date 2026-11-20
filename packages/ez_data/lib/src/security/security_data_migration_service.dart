import 'dart:convert';

import '../accounts/account_list_format.dart';
import '../finance/encrypted_finance_repository.dart';
import '../finance/finance_repository.dart';
import 'package:ez_domain/ez_domain.dart';
import '../memory/encrypted_memory_repository.dart';
import '../memory/memory_repository.dart';
import '../media/media_storage.dart';
import '../recurrence/encrypted_recurrence_repository.dart';
import '../recurrence/encrypted_recurrence_exception_repository.dart';
import '../recurrence/recurrence_exception_repository.dart';
import '../recurrence/recurrence_repository.dart';
import '../shifts/shift_schedule_list_format.dart';
import '../shopping/shopping_hidden_template_format.dart';
import '../shopping/shopping_list_format.dart';
import '../storage/entity_list_format.dart';
import '../storage/local_entity_list_store.dart';
import '../storage/local_storage_scope.dart';
import '../tools/encrypted_tool_data_repository.dart';
import '../tools/tool_data_repository.dart';
import 'app_cipher.dart';
import 'encrypted_entity_list_store.dart';
import 'encrypted_json_store.dart';
import 'secure_entity_backend.dart';

class SecurityDataMigrationSnapshot {
  const SecurityDataMigrationSnapshot({
    this.memoryItems,
    this.shiftSchedules,
    this.accounts,
    this.recurrenceSeries,
    this.recurrenceExceptions,
    this.financeEntries,
    this.toolData,
    this.shoppingLists,
    this.shoppingHiddenTemplates,
  });

  final List<MemoryItem>? memoryItems;
  final List<ShiftSchedule>? shiftSchedules;
  final List<AccountItem>? accounts;
  final List<RecurrenceSeries>? recurrenceSeries;
  final List<RecurrenceOccurrenceException>? recurrenceExceptions;
  final List<FinanceEntry>? financeEntries;
  final ToolDataSnapshot? toolData;
  final List<ShoppingList>? shoppingLists;
  final List<ShoppingHiddenTemplate>? shoppingHiddenTemplates;
}

class SecurityDataMigrationService {
  const SecurityDataMigrationService(this.storage);

  final LocalStorageScope storage;

  Future<SecurityDataMigrationSnapshot> snapshotEncryptedData(
    AppCipher? cipher,
  ) async {
    if (cipher == null) {
      return const SecurityDataMigrationSnapshot();
    }

    final store = EncryptedJsonStore(cipher: cipher);
    final plainMemory = storage.memoryRepository;
    final plainRecurrence = storage.recurrenceRepository;
    final plainRecurrenceExceptions = storage.recurrenceExceptionRepository;
    final backend = storage.secureEntityBackend;
    return SecurityDataMigrationSnapshot(
      memoryItems: await EncryptedMemoryRepository(
        store: store,
        plainRepository: plainMemory,
        backend: backend,
      ).loadAll(),
      shiftSchedules:
          await _underPin(shiftScheduleListFormat, store, backend).loadAll(),
      accounts: await _underPin(accountListFormat, store, backend).loadAll(),
      recurrenceSeries: await EncryptedRecurrenceRepository(
        store: store,
        plainRepository: plainRecurrence,
        backend: backend,
      ).loadAll(),
      recurrenceExceptions: await EncryptedRecurrenceExceptionRepository(
        store: store,
        plainRepository: plainRecurrenceExceptions,
        backend: backend,
      ).loadAll(),
      financeEntries: await EncryptedFinanceRepository(
        store: store,
        plainRepository: storage.financeRepository,
        backend: backend,
      ).loadAll(),
      toolData: await EncryptedToolDataRepository(
        store: store,
        plainRepository: storage.toolDataRepository,
        backend: backend,
      ).load(),
      shoppingLists:
          await _underPin(shoppingListFormat, store, backend).loadAll(),
      shoppingHiddenTemplates: await _underPin(
        shoppingHiddenTemplateFormat,
        store,
        backend,
      ).loadAll(),
    );
  }

  Future<void> encryptPlainData({
    required AppCipher cipher,
    required SecurityDataMigrationSnapshot snapshot,
  }) async {
    final repositories = _EncryptedRepositories(cipher, storage);
    final mediaStorage = MediaStorage();
    Map<String, String> mediaMigration = const {};
    try {
      final sourceItems =
          snapshot.memoryItems ?? await repositories.plainMemory.loadAll();
      mediaMigration = await mediaStorage.stageEncryption(
        mediaReferencesOf(
          items: sourceItems,
          series: snapshot.recurrenceSeries ??
              await repositories.recurrence.loadAll(),
          exceptions: snapshot.recurrenceExceptions ??
              await repositories.recurrenceExceptions.loadAll(),
        ),
        cipher,
      );
      // Записи не переписываются: в них лежит чистое имя вложения, а
      // шифрование на диске — дело устройства. Раньше сюда попадал хвост
      // `.ezm`, и телефон с PIN рассылал остальным имена, которых у них нет.
      await repositories.memory.replaceAll(sourceItems);
      final verifiedItems = await repositories.memory.loadAll();
      if (verifiedItems.length != sourceItems.length) {
        throw StateError('Encrypted memory verification failed');
      }
      await repositories.plainMemory.replaceAll(const []);

      await repositories.encryptList(
        shiftScheduleListFormat,
        snapshot.shiftSchedules,
      );
      await repositories.encryptList(accountListFormat, snapshot.accounts);
      await repositories.encryptList(
        shoppingListFormat,
        snapshot.shoppingLists,
      );
      await repositories.encryptList(
        shoppingHiddenTemplateFormat,
        snapshot.shoppingHiddenTemplates,
      );

      if (snapshot.recurrenceSeries != null) {
        await repositories.recurrence.replaceAll(snapshot.recurrenceSeries!);
      } else {
        await repositories.recurrence.loadAll();
      }
      await repositories.plainRecurrence.replaceAll(const []);
      if (snapshot.recurrenceExceptions != null) {
        await repositories.recurrenceExceptions
            .replaceAll(snapshot.recurrenceExceptions!);
      } else {
        await repositories.recurrenceExceptions.loadAll();
      }
      await repositories.plainRecurrenceExceptions.replaceAll(const []);
      final financeEntries =
          snapshot.financeEntries ?? await repositories.plainFinance.loadAll();
      await repositories.finance.replaceAll(financeEntries);
      final verifiedFinance = await repositories.finance.loadAll();
      if (!_sameFinanceEntries(financeEntries, verifiedFinance)) {
        throw StateError('Encrypted finance migration verification failed');
      }
      await repositories.plainFinance.replaceAll(const []);
      final toolData =
          snapshot.toolData ?? await repositories.plainToolData.load();
      await repositories.toolData.replaceAll(toolData);
      final verifiedToolData = await repositories.toolData.load();
      if (!_sameToolData(toolData, verifiedToolData)) {
        throw StateError('Encrypted tool data migration verification failed');
      }
      await repositories.plainToolData.replaceAll(const ToolDataSnapshot());
      await mediaStorage.commitMigration(mediaMigration);
    } catch (_) {
      await mediaStorage.rollbackMigration(mediaMigration);
      rethrow;
    }
  }

  Future<void> decryptToPlainData(AppCipher cipher) async {
    final store = EncryptedJsonStore(cipher: cipher);

    final plainMemory = storage.memoryRepository;
    final backend = storage.secureEntityBackend;
    final memoryRepository = EncryptedMemoryRepository(
      store: store,
      plainRepository: plainMemory,
      backend: backend,
    );
    final encryptedItems = await memoryRepository.loadAll();
    final plainRecurrence = storage.recurrenceRepository;
    final plainRecurrenceExceptions = storage.recurrenceExceptionRepository;
    final recurrenceRepository = EncryptedRecurrenceRepository(
      store: store,
      plainRepository: plainRecurrence,
      backend: backend,
    );
    final exceptionRepository = EncryptedRecurrenceExceptionRepository(
      store: store,
      plainRepository: plainRecurrenceExceptions,
      backend: backend,
    );
    final encryptedSeries = await recurrenceRepository.loadAll();
    final encryptedExceptions = await exceptionRepository.loadAll();
    final mediaStorage = MediaStorage();
    final mediaMigration = await mediaStorage.stageDecryption(
      mediaReferencesOf(
        items: encryptedItems,
        series: encryptedSeries,
        exceptions: encryptedExceptions,
      ),
      cipher,
    );
    try {
      await plainMemory.replaceAll(encryptedItems);
      await backend?.replaceSecureEntities(
        EncryptedMemoryRepository.entityKind,
        const [],
      );
      await store.remove(EncryptedMemoryRepository.storageKey);

      await _decryptList(shiftScheduleListFormat, store, backend);
      await _decryptList(accountListFormat, store, backend);
      await _decryptList(shoppingListFormat, store, backend);
      await _decryptList(shoppingHiddenTemplateFormat, store, backend);

      await plainRecurrence.replaceAll(encryptedSeries);
      await backend?.replaceSecureEntities(
        EncryptedRecurrenceRepository.entityKind,
        const [],
      );
      await store.remove(EncryptedRecurrenceRepository.storageKey);
      await plainRecurrenceExceptions.replaceAll(encryptedExceptions);
      await backend?.replaceSecureEntities(
        EncryptedRecurrenceExceptionRepository.entityKind,
        const [],
      );
      await store.remove(EncryptedRecurrenceExceptionRepository.storageKey);

      final financeRepository = EncryptedFinanceRepository(
        store: store,
        plainRepository: storage.financeRepository,
        backend: backend,
      );
      final financeEntries = await financeRepository.loadAll();
      await storage.financeRepository.replaceAll(financeEntries);
      final verifiedFinance = await storage.financeRepository.loadAll();
      if (!_sameFinanceEntries(financeEntries, verifiedFinance)) {
        throw StateError('Plain finance migration verification failed');
      }
      await backend?.replaceSecureEntities(
        EncryptedFinanceRepository.entityKind,
        const [],
      );
      await store.remove(EncryptedFinanceRepository.storageKey);

      final toolDataRepository = EncryptedToolDataRepository(
        store: store,
        plainRepository: storage.toolDataRepository,
        backend: backend,
      );
      final toolData = await toolDataRepository.load();
      await storage.toolDataRepository.replaceAll(toolData);
      final verifiedToolData = await storage.toolDataRepository.load();
      if (!_sameToolData(toolData, verifiedToolData)) {
        throw StateError('Plain tool data migration verification failed');
      }
      await backend?.replaceSecureEntities(
        EncryptedToolDataRepository.entityKind,
        const [],
      );
      await store.remove(EncryptedToolDataRepository.storageKey);
      await mediaStorage.commitMigration(mediaMigration);
    } catch (_) {
      await mediaStorage.rollbackMigration(mediaMigration);
      rethrow;
    }
  }
}

bool _sameFinanceEntries(List<FinanceEntry> first, List<FinanceEntry> second) {
  final firstJson = first.map((item) => jsonEncode(item.toJson())).toList()
    ..sort();
  final secondJson = second.map((item) => jsonEncode(item.toJson())).toList()
    ..sort();
  if (firstJson.length != secondJson.length) return false;
  for (var index = 0; index < firstJson.length; index++) {
    if (firstJson[index] != secondJson[index]) return false;
  }
  return true;
}

bool _sameToolData(ToolDataSnapshot first, ToolDataSnapshot second) =>
    jsonEncode(first.toJson()) == jsonEncode(second.toJson());

class _EncryptedRepositories {
  _EncryptedRepositories(AppCipher cipher, LocalStorageScope storage)
      : store = EncryptedJsonStore(cipher: cipher),
        plainMemory = storage.memoryRepository,
        plainRecurrence = storage.recurrenceRepository,
        plainRecurrenceExceptions = storage.recurrenceExceptionRepository,
        plainFinance = storage.financeRepository,
        plainToolData = storage.toolDataRepository,
        backend = storage.secureEntityBackend;

  final EncryptedJsonStore store;
  final MemoryRepository plainMemory;
  final RecurrenceRepository plainRecurrence;
  final RecurrenceExceptionRepository plainRecurrenceExceptions;
  final FinanceRepository plainFinance;
  final ToolDataRepository plainToolData;
  final SecureEntityBackend? backend;

  EncryptedMemoryRepository get memory => EncryptedMemoryRepository(
        store: store,
        plainRepository: plainMemory,
        backend: backend,
      );




  /// Переносит список под PIN: из [snapshot], снятого до смены ключа, или
  /// из открытого хранилища — и стирает открытое.
  Future<void> encryptList<T>(
    EntityListFormat<T> format,
    List<T>? snapshot,
  ) async {
    final encrypted = _underPin(format, store, backend);
    if (snapshot != null) {
      await encrypted.saveAll(snapshot);
    } else {
      await encrypted.loadAll();
    }
    await LocalEntityListStore(format).saveAll(const []);
  }

  EncryptedRecurrenceRepository get recurrence => EncryptedRecurrenceRepository(
        store: store,
        plainRepository: plainRecurrence,
        backend: backend,
      );

  EncryptedRecurrenceExceptionRepository get recurrenceExceptions =>
      EncryptedRecurrenceExceptionRepository(
        store: store,
        plainRepository: plainRecurrenceExceptions,
        backend: backend,
      );

  EncryptedFinanceRepository get finance => EncryptedFinanceRepository(
        store: store,
        plainRepository: plainFinance,
        backend: backend,
      );

  EncryptedToolDataRepository get toolData => EncryptedToolDataRepository(
        store: store,
        plainRepository: plainToolData,
        backend: backend,
      );
}

/// Список под PIN, переезжающий из открытого хранилища того же вида.
EncryptedEntityListStore<T> _underPin<T>(
  EntityListFormat<T> format,
  EncryptedJsonStore store,
  SecureEntityBackend? backend,
) {
  final plain = LocalEntityListStore(format);
  return EncryptedEntityListStore(
    format: format,
    store: store,
    loadPlain: plain.loadAll,
    savePlain: plain.saveAll,
    backend: backend,
  );
}

/// Снимает список из-под PIN: в открытое хранилище, зашифрованное стирается.
Future<void> _decryptList<T>(
  EntityListFormat<T> format,
  EncryptedJsonStore store,
  SecureEntityBackend? backend,
) async {
  await LocalEntityListStore(format)
      .saveAll(await _underPin(format, store, backend).loadAll());
  await backend?.replaceSecureEntities(format.entityKind, const []);
  await store.remove(format.encryptedKey);
}
