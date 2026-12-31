import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'backup_restore_data.dart';

import 'backup_media_store_io.dart';
import '../security/app_cipher.dart';
import '../security/background_aes.dart';
import '../security/password_key.dart';

Future<String?> createStreamingBackup({
  required String password,
  required String format,
  required int version,
  required BackupRestoreData data,
  String? temporaryRoot,
  AppCipher? mediaCipher,
}) async {
  final temp = temporaryRoot == null
      ? await getTemporaryDirectory()
      : Directory(temporaryRoot);
  final root = await temp.createTemp('backup_');
  try {
    final staging = Directory(p.join(root.path, 'content'));
    final mediaDirectory = Directory(p.join(staging.path, 'media'));
    await mediaDirectory.create(recursive: true);
    final mediaEntries = <Map<String, String>>[];
    var mediaIndex = 0;
    final salt = _randomBytes(16);
    final key = await derivePasswordKey(password, salt);

    final references = data.mediaReferences;
    await for (final source in portableMedia(references, mediaCipher)) {
      final archivePath = 'media/${mediaIndex++}.bin';
      final nonce = _randomBytes(12);
      final box = await aesGcmSeal(source.bytes, key: key, nonce: nonce);
      await File(p.join(staging.path, archivePath)).writeAsBytes(
        box.cipherText,
      );
      mediaEntries.add({
        'fileName': source.fileName,
        'archivePath': archivePath,
        'nonce': base64Encode(nonce),
        'mac': base64Encode(box.mac.bytes),
      });
    }

    final payload = utf8.encode(jsonEncode({
      'exportedAt': DateTime.now().toIso8601String(),
      ...data.toPayload(),
      'mediaEntries': mediaEntries,
    }));
    final payloadNonce = _randomBytes(12);
    final payloadBox = await aesGcmSeal(payload, key: key, nonce: payloadNonce);
    await File(p.join(staging.path, 'payload.bin')).writeAsBytes(
      payloadBox.cipherText,
    );
    final manifest = File(p.join(staging.path, 'manifest.json'));
    await manifest.writeAsString(jsonEncode({
      'format': format,
      'version': version,
      'kdf': 'pbkdf2-hmac-sha256',
      'iterations': passwordKeyIterations,
      'cipher': 'aes-256-gcm',
      'salt': base64Encode(salt),
      'payloadNonce': base64Encode(payloadNonce),
      'payloadMac': base64Encode(payloadBox.mac.bytes),
    }));

    final output = p.join(root.path, 'ezhednevnik_v2_backup.zip');
    await ZipFileEncoder().zipDirectory(staging, filename: output);
    await staging.delete(recursive: true);
    return output;
  } on Object {
    if (await root.exists()) await root.delete(recursive: true);
    rethrow;
  }
}

List<int> _randomBytes(int length) {
  final random = Random.secure();
  return List<int>.generate(length, (_) => random.nextInt(256));
}

Future<void> deleteStreamingBackup(String path) async {
  final file = File(path);
  final parent = file.parent;
  if (await parent.exists()) await parent.delete(recursive: true);
}
