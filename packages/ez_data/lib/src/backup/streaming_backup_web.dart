import 'backup_restore_data.dart';
import '../security/app_cipher.dart';

Future<String?> createStreamingBackup({
  required String password,
  required String format,
  required int version,
  required BackupRestoreData data,
  String? temporaryRoot,
  AppCipher? mediaCipher,
}) async =>
    null;

Future<void> deleteStreamingBackup(String path) async {}
