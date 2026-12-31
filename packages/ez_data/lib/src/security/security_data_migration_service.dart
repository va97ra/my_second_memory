import '../accounts/account_list_format.dart';
import '../accounts/encrypted_account_repository.dart';
import '../accounts/local_account_repository.dart';
import '../backup/backup_restore_data.dart';
import '../finance/encrypted_finance_repository.dart';
import '../finance/finance_budget_format.dart';
import '../finance/finance_budget_repository.dart';
import '../media/media_storage.dart';
import '../memory/encrypted_memory_repository.dart';
import '../memory/legacy_memory.dart';
import '../recurrence/encrypted_recurrence_repository.dart';
import '../recurrence/encrypted_recurrence_exception_repository.dart';
import '../shifts/encrypted_shift_schedule_repository.dart';
import '../shifts/local_shift_schedule_repository.dart';
import '../shifts/shift_schedule_list_format.dart';
import '../shopping/encrypted_shopping_list_repository.dart';
import '../shopping/local_shopping_list_repository.dart';
import '../shopping/shopping_hidden_template_format.dart';
import '../shopping/shopping_hidden_template_repository.dart';
import '../shopping/shopping_list_format.dart';
import '../storage/diary_repositories.dart';
import '../storage/local_storage_scope.dart';
import '../tools/encrypted_tool_data_repository.dart';
import 'app_cipher.dart';
import 'encrypted_json_store.dart';

/// Перенос нужен только при включении и снятии PIN. Смена PIN сохраняет
/// прежний ключ и не должна запускать запись данных.
class SecurityDataMigrationService {
  const SecurityDataMigrationService(this.storage);

  final LocalStorageScope storage;

  DiaryRepositories get _plain => DiaryRepositories(
        memoryRepository: storage.memoryRepository,
        recurrenceRepository: storage.recurrenceRepository,
        recurrenceExceptionRepository: storage.recurrenceExceptionRepository,
        financeRepository: storage.financeRepository,
        toolDataRepository: storage.toolDataRepository,
        accountRepository: const LocalAccountRepository(),
        shiftScheduleRepository: const LocalShiftScheduleRepository(),
        shoppingListRepository: const LocalShoppingListRepository(),
        shoppingHiddenTemplateRepository:
            const LocalShoppingHiddenTemplateRepository(),
        financeBudgetRepository: const LocalFinanceBudgetRepository(),
      );

  /// Одинаковый набор разделов для переноса под PIN и восстановления.
  DiaryRepositories protectedRepositories(AppCipher cipher) {
    final store = EncryptedJsonStore(cipher: cipher);
    final backend = storage.secureEntityBackend;
    final plain = _plain;
    return DiaryRepositories(
      memoryRepository: EncryptedMemoryRepository(
          store: store,
          backend: backend,
          plainRepository: plain.memoryRepository),
      recurrenceRepository: EncryptedRecurrenceRepository(
          store: store,
          backend: backend,
          plainRepository: plain.recurrenceRepository!),
      recurrenceExceptionRepository: EncryptedRecurrenceExceptionRepository(
          store: store,
          backend: backend,
          plainRepository: plain.recurrenceExceptionRepository!),
      financeRepository: EncryptedFinanceRepository(
          store: store,
          backend: backend,
          plainRepository: plain.financeRepository),
      toolDataRepository: EncryptedToolDataRepository(
          store: store,
          backend: backend,
          plainRepository: plain.toolDataRepository),
      accountRepository: EncryptedAccountRepository(
          store: store,
          backend: backend,
          plainRepository: plain.accountRepository),
      shiftScheduleRepository: EncryptedShiftScheduleRepository(
          store: store,
          backend: backend,
          plainRepository: plain.shiftScheduleRepository),
      shoppingListRepository: EncryptedShoppingListRepository(
          store: store,
          backend: backend,
          plainRepository: plain.shoppingListRepository),
      shoppingHiddenTemplateRepository:
          EncryptedShoppingHiddenTemplateRepository(
              store: store,
              backend: backend,
              plainRepository: plain.shoppingHiddenTemplateRepository),
      financeBudgetRepository: EncryptedFinanceBudgetRepository(
          store: store,
          backend: backend,
          plainRepository: plain.financeBudgetRepository),
    );
  }

  /// Закончить откат до публикации состояния сеанса. Без PIN журнал
  /// защищает и SQLite, и настройки. На Web он нужен в обоих режимах.
  Future<bool> recoverInterruptedRestore(AppCipher? cipher) async {
    if (cipher != null && storage.secureEntityBackend != null) return false;
    return storage.restoreJournal.recover(
        () => cipher == null ? _plain : protectedRepositories(cipher), cipher);
  }

  Future<void> encryptPlainData({required AppCipher cipher}) async {
    // Владельцы разделов при первом чтении переносят открытые строки под
    // PIN. При повторном запуске уже перенесённые строки читаются как есть.
    final data = await protectedRepositories(cipher).readRecords();
    final remaining = await _plain.readRecords();
    if (!remaining.hasSameRecords(BackupRestoreData.empty)) {
      // Прерывание при снятии PIN могло оставить открытые дубликаты.
      // Нельзя стирать их, пока не сверили содержимое каждого раздела.
      if (!data.includesSectionsOf(remaining)) {
        throw StateError('Unverified plain data remains');
      }
      await _plain.writeVerified(BackupRestoreData.empty);
    }
    final media = MediaStorage();
    final staged = await media.stageEncryption(data.mediaReferences, cipher);
    await media.commitMigration(staged);
  }

  Future<void> decryptToPlainData(AppCipher cipher) async {
    final protected = await protectedRepositories(cipher).readRecords();
    final media = MediaStorage();
    final staged =
        await media.stageDecryption(protected.mediaReferences, cipher);
    try {
      // Все разделы должны пережить запись и перечитывание. При отказе
      // хранилища исходные зашифрованные строки остаются на месте.
      await _plain.writeVerified(protected);
      if (storage.secureEntityBackend != null) {
        await LegacyMemory.releaseRemainder(EncryptedJsonStore(cipher: cipher));
      }
    } on Object {
      await media.rollbackMigration(staged);
      rethrow;
    }
    // После начала очистки единственный оставшийся файл откатывать нельзя.
    await _clearProtected(cipher);
    await media.commitMigration(staged);
  }

  Future<void> _clearProtected(AppCipher cipher) async {
    final store = EncryptedJsonStore(cipher: cipher);
    final backend = storage.secureEntityBackend;
    final kinds = {
      EncryptedMemoryRepository.entityKind:
          EncryptedMemoryRepository.storageKey,
      EncryptedRecurrenceRepository.entityKind:
          EncryptedRecurrenceRepository.storageKey,
      EncryptedRecurrenceExceptionRepository.entityKind:
          EncryptedRecurrenceExceptionRepository.storageKey,
      EncryptedFinanceRepository.entityKind:
          EncryptedFinanceRepository.storageKey,
      EncryptedToolDataRepository.entityKind:
          EncryptedToolDataRepository.storageKey,
      for (final format in [
        accountListFormat,
        shiftScheduleListFormat,
        shoppingListFormat,
        shoppingHiddenTemplateFormat,
        financeBudgetFormat
      ])
        format.entityKind: format.encryptedKey,
    };
    for (final key in kinds.values) {
      await store.remove(key);
    }
    if (backend == null) return;
    await backend.transaction(() async {
      for (final kind in kinds.keys) {
        await backend.replaceSecureEntities(kind, const []);
      }
    });
  }
}
