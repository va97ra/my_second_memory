import '../security/app_cipher.dart';
import '../storage/diary_repositories.dart';
import 'backup_media_store.dart';
import 'backup_restore_data.dart';
import 'restore_journal.dart';

/// За замену отвечает одна транзакция SQLite или журнал прежних записей.
/// Существующие файлы не трогаем, добавленные убираем только после
/// подтверждённого возврата прежнего дневника.
class DiaryRestore {
  const DiaryRestore({required this.journal, required this.transaction})
      : assert(journal == null || transaction == null);

  final RestoreJournal? journal;
  final Future<void> Function(Future<void> Function())? transaction;

  Future<void> replace(
      BackupRestoreData data, DiaryRepositories diary, AppCipher? cipher,
      {BackupRestoreData? expected}) async {
    data.checkIdentifiers();
    diary.checkRepositories(data);
    final previous = await diary.readRecords();
    if (expected != null && !previous.hasSameRecords(expected)) {
      throw const DiaryChangedException();
    }
    final added = await writeBackupMedia(data.media, cipher: cipher);
    var started = false;
    try {
      await journal?.begin(previous, cipher);
      started = true;
      if (transaction case final atomic?) {
        await atomic(() => diary.writeVerified(data));
      } else {
        await diary.writeVerified(data);
      }
    } on Object catch (error, stackTrace) {
      try {
        if (!started) {
          if (await journal?.read() != null) {
            throw StateError('Restore journal could not be verified');
          }
        } else if (transaction == null) {
          await diary.writeVerified(previous, rollback: true);
          await journal?.finish();
        } else if (!(await diary.readRecords()).hasSameRecords(previous)) {
          throw StateError('Could not confirm rollback');
        }
      } on Object catch (rollback) {
        throw BackupRollbackException(error, rollback);
      }
      try {
        await removeBackupMedia(added);
      } on Object {
        // Отдельный лишний файл не должен скрывать причину сбоя.
      }
      Error.throwWithStackTrace(error, stackTrace);
    }

    // Записи уже проверены. Если связь оборвалась при удалении журнала,
    // он мог исчезнуть. Начинать откат без него опасно: ещё один сбой
    // оставит смесь двух дневников. Решение примет повторное открытие.
    try {
      await journal?.finish();
    } on Object catch (error) {
      throw BackupRollbackException(
          StateError('Could not confirm restore completion'), error);
    }
  }
}

final class BackupRollbackException implements Exception {
  const BackupRollbackException(this.restoreError, this.rollbackError);
  final Object restoreError;
  final Object rollbackError;
}

/// Пока человек читал предупреждение, например, пришли данные с компьютера.
final class DiaryChangedException implements Exception {
  const DiaryChangedException();
}
