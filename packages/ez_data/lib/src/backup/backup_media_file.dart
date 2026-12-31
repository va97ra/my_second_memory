import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;

import '../security/background_aes.dart';

/// Вложение, прочитанное из копии.
///
/// Разбор копии файлов не пишет: на диск они ложатся только при самом
/// восстановлении, вместе с записями, и уходят, если восстановление
/// откатилось. Иначе отменённое или сорвавшееся восстановление оставляло бы
/// чужие файлы, на которые не ссылается ничто.
final class BackupMediaFile {
  BackupMediaFile(this.fileName, this.bytes) {
    // Старые копии хранят имя с .ezm. Пути и посторонние файлы
    // не должны попасть в каталог документов даже при импорте JSON.
    if (!_supported.hasMatch(fileName) || bytes.isEmpty) {
      throw const FormatException('Invalid backup attachment');
    }
  }

  static final _supported = RegExp(
    r'^[\w.-]+\.(?:jpe?g|png|webp|gif|m4a|aac|mp3|wav|ogg|heic)(?:\.ezm)?$',
    caseSensitive: false,
  );
  final String fileName;
  final List<int> bytes;
}

/// Вложения из JSON-копии: имя и байты в base64.
List<BackupMediaFile> readJsonBackupMedia(List<dynamic> mediaFiles) => [
      for (final entry in mediaFiles)
        _jsonMediaFile(Map<String, Object?>.from(entry as Map)),
    ];

BackupMediaFile _jsonMediaFile(Map<String, Object?> media) {
  final bytesBase64 = media['bytesBase64'] as String?;
  // В копиях до 1.1.0 имя лежит рядом с исходным путём; берётся имя, оно и
  // тогда было тем же, что в ссылке.
  final fileName = media['fileName'] as String? ??
      (media['originalPath'] as String?)?.split(RegExp(r'[\\/]')).last;
  if (fileName == null || bytesBase64 == null) {
    throw const FormatException('Missing backup attachment');
  }
  return BackupMediaFile(fileName, base64Decode(bytesBase64));
}

/// Вложения из потоковой копии: каждый файл лежит в архиве отдельно и, если
/// копия под паролем, зашифрован своим nonce.
Future<List<BackupMediaFile>> readStreamingBackupMedia({
  required List<dynamic> mediaEntries,
  required Map<String, List<int>> archiveFiles,
  List<int>? encryptionKey,
}) async {
  final files = <BackupMediaFile>[];
  for (final rawEntry in mediaEntries) {
    final entry = Map<String, Object?>.from(rawEntry as Map);
    final archivePath = entry['archivePath'] as String?;
    var bytes = archivePath == null ? null : archiveFiles[archivePath];
    if (archivePath == null || bytes == null) {
      throw const FormatException('Missing archive member');
    }
    if (encryptionKey != null) {
      bytes = await aesGcmOpen(
        SecretBox(
          bytes,
          nonce: base64Decode(entry['nonce'] as String),
          mac: Mac(base64Decode(entry['mac'] as String)),
        ),
        key: encryptionKey,
      );
    }
    files.add(BackupMediaFile(
      entry['fileName'] as String? ?? p.basename(archivePath),
      bytes,
    ));
  }
  return files;
}

/// Старая копия содержит вложение под ключом исходного устройства.
final class BackupMediaKeyException implements Exception {
  const BackupMediaKeyException();
}

/// Такое имя уже занято другим содержимым.
final class BackupMediaConflictException implements Exception {
  const BackupMediaConflictException();
}

/// Веб-версия не может сохранить отдельные файлы из копии устройства.
final class BackupMediaUnsupportedException implements Exception {
  const BackupMediaUnsupportedException();
}
