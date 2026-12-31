import 'package:ez_core/ez_core.dart';
import 'package:ez_data/ez_data.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_diary_operations.dart';
import '../../../shared/state/error_journal_provider.dart';
import '../../../shared/files/save_user_file.dart';
import '../state/backup_file_rules.dart';
import '../state/backup_providers.dart';
import '../state/last_backup_provider.dart';
import 'widgets/backup_download_dialog.dart';
import 'widgets/backup_password_dialog.dart';
import 'widgets/backup_restore_dialog.dart';

/// Снятие и восстановление резервной копии.
///
/// Каждый шаг, который спрашивает человека — пароль, место сохранения, файл —
/// живёт здесь; сама копия собирается и разбирается в [BackupService].
class BackupActions {
  const BackupActions({required this.context, required this.ref});

  final BuildContext context;
  final WidgetRef ref;

  BackupService get _service => ref.read(backupServiceProvider);

  Future<void> export() async {
    final strings = AppStrings.of(context);
    final password = await askBackupPassword(
      context,
      title: strings.createBackupPassword,
      confirmPassword: true,
      submitLabel: strings.save,
    );
    if (!context.mounted || password == null || password.isEmpty) return;
    final service = _service;
    final journal = ref.read(errorJournalProvider);

    String? temporaryPath;
    try {
      final createdAt = DateTime.now();
      final fileName = backupFileName(createdAt);
      // Крупная копия пишется во временный файл, чтобы не держать её в памяти
      // целиком; мелкая приходит байтами.
      final bytes = await ref
          .read(localDiaryOperationsProvider.notifier)
          .exclusive(() async {
        if (!context.mounted || !identical(service, _service)) {
          throw StateError('Diary was locked');
        }
        temporaryPath = await service.createStreamingBackupFile(password);
        return temporaryPath == null
            ? await service.createEncryptedBackupZip(password)
            : null;
      });
      if (!context.mounted || !identical(service, _service)) return;

      final saved = await saveUserFile(
        fileName: fileName,
        type: const XTypeGroup(
          label: 'ZIP',
          extensions: ['zip'],
          mimeTypes: ['application/zip'],
        ),
        bytes: bytes,
        sourcePath: temporaryPath,
      );
      if (!context.mounted || saved == SavedTo.nowhere) return;
      if (saved == SavedTo.browser) {
        final confirmed = await confirmBackupDownload(context, fileName);
        if (!confirmed || !context.mounted) return;
      }
      if (!identical(service, _service)) return;
      try {
        await ref.read(lastBackupProvider.notifier).save(createdAt);
      } on Object catch (error, stack) {
        journal?.capture(ErrorArea.backupExport, error, stack);
        _show(strings.backupDateNotSaved);
        return;
      }
      _show(saved == SavedTo.downloads
          ? strings.backupSavedToDownloads
          : strings.backupCreated);
    } on Object catch (error, stack) {
      journal?.capture(ErrorArea.backupExport, error, stack);
      _show(strings.backupCreateFailed);
    } finally {
      await _deleteTemporary(service, temporaryPath);
    }
  }

  Future<void> _deleteTemporary(
      BackupService service, String? temporaryPath) async {
    if (temporaryPath == null) return;
    try {
      await service.deleteTemporaryBackup(temporaryPath);
    } on Object {
      // Систему временных файлов приберёт за нами.
    }
  }

  /// Восстановление стирает то, что лежит сейчас, поэтому его подтверждают.
  Future<bool> confirmImport(BackupPreview preview) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => BackupRestoreDialog(preview: preview),
    );
    return confirmed ?? false;
  }

  Future<void> import() async {
    final strings = AppStrings.of(context);
    final journal = ref.read(errorJournalProvider);
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(label: 'Backup', extensions: ['zip', 'json']),
        ],
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      final encrypted = looksLikeZip(bytes);
      String? password;
      if (encrypted) {
        if (!context.mounted) return;
        password = await askBackupPassword(
          context,
          title: strings.enterBackupPassword,
          confirmPassword: false,
          submitLabel: strings.importBackup,
        );
        if (password == null || password.isEmpty) return;
      }

      if (!context.mounted) return;
      final service = _service;
      final data = await service.parseBackupBytes(bytes, password: password);
      if (!context.mounted || !identical(service, _service)) return;
      final current = await ref
          .read(localDiaryOperationsProvider.notifier)
          .exclusive(service.readRecords);
      if (!context.mounted || !identical(service, _service)) return;
      if (!await confirmImport(BackupPreview(data, current))) return;
      if (!context.mounted || !identical(service, _service)) return;
      await ref.read(localDiaryOperationsProvider.notifier).exclusive(() async {
        if (!context.mounted || !identical(service, _service)) {
          throw StateError('Diary was locked');
        }
        await service.restore(data, expected: current);
      });
      _show(strings.backupRestored);
    } on BackupPasswordException {
      _show(strings.invalidBackupPassword);
    } on Object catch (error, stack) {
      journal?.capture(ErrorArea.backupImport, error, stack);
      _show(switch (error) {
        BackupMediaKeyException() => strings.backupMediaKeyRequired,
        BackupMediaConflictException() => strings.backupMediaConflict,
        BackupMediaUnsupportedException() => strings.backupMediaUnsupported,
        DiaryChangedException() => strings.backupDiaryChanged,
        BackupRollbackException() => strings.backupRollbackFailed,
        FormatException() => strings.invalidBackupFile,
        _ => strings.backupRestoreFailed,
      });
    }
  }

  void _show(String text) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}
