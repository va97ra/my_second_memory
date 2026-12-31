import '../../../shared/state/saved_moment_controller.dart';

/// Когда человек в последний раз сохранил резервную копию.
final lastBackupProvider = savedMomentProvider('last_backup_v1');

/// Две недели — срок, после которого копию пора обновить.
bool isBackupStale(DateTime lastBackup, DateTime now) =>
    now.difference(lastBackup) > const Duration(days: 14);
