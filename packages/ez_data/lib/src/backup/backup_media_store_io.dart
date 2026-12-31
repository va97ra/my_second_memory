import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart' show listEquals;

import '../media/media_storage_io.dart';
import '../security/app_cipher.dart';
import 'backup_media_file.dart';

/// И в JSON, и в потоковую копию кладём одни и те же байты.
/// Шифрование копии выполняется паролем архива, независимо от PIN.
Stream<BackupMediaFile> portableMedia(
  Iterable<String> references,
  AppCipher? cipher,
) async* {
  final storage = MediaStorage();
  for (final name in MediaStorage.storedNames(references)) {
    // Файл с другого устройства мог пока не загрузиться. Саму ссылку
    // сохраним в записи как раньше. Ошибку чтения не скрываем.
    if (!await storage.exists(name)) continue;
    yield BackupMediaFile(name, await storage.readPlainBytes(name, cipher));
  }
}

Future<List<Map<String, Object?>>> collectBackupMedia(
  Iterable<String> references, {
  AppCipher? cipher,
}) async {
  final media = <Map<String, Object?>>[];
  await for (final file in portableMedia(references, cipher)) {
    media.add({
      'fileName': file.fileName,
      'bytesBase64': base64Encode(file.bytes),
    });
  }
  return media;
}

Future<Uint8List> _plainBytes(BackupMediaFile file, AppCipher? cipher) async {
  if (!file.fileName.endsWith(MediaStorage.encryptedExtension)) {
    return Uint8List.fromList(file.bytes);
  }
  if (cipher == null) throw const BackupMediaKeyException();
  try {
    return await cipher.decryptBytes(file.bytes);
  } on SecretBoxAuthenticationError {
    throw const BackupMediaKeyException();
  }
}

/// Файлы уже существующего дневника нельзя перезаписывать даже временно.
/// Совпавшее имя допустимо при повторном импорте тех же байтов.
Future<List<String>> writeBackupMedia(
  List<BackupMediaFile> files, {
  AppCipher? cipher,
}) async {
  if (files.isEmpty) return const [];
  await MediaStorage.initialize();
  final storage = MediaStorage();
  final added = <String>[];
  try {
    for (final media in files) {
      final name = MediaStorage.referenceFor(media.fileName);
      final bytes = await _plainBytes(media, cipher);
      if (await storage.exists(name)) {
        if (!listEquals(await storage.readPlainBytes(name, cipher), bytes)) {
          throw const BackupMediaConflictException();
        }
        continue;
      }
      final file = File(MediaStorage.resolve(name, encrypted: cipher != null));
      await file.create(exclusive: true);
      added.add(file.path);
      await storage.writePlainBytes(name, bytes, cipher);
      if (!listEquals(await storage.readPlainBytes(name, cipher), bytes)) {
        throw StateError('Attachment verification failed');
      }
    }
  } on Object {
    await removeBackupMedia(added);
    rethrow;
  }
  return added;
}

Future<void> removeBackupMedia(List<String> paths) async {
  for (final path in paths) {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }
}
