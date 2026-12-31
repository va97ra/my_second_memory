import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cryptography/cryptography.dart';

import '../storage/diary_repositories.dart';
import 'backup_media_file.dart';
import 'backup_layout.dart';
import 'backup_media_store.dart';
import 'diary_restore.dart';
import 'restore_journal.dart';
import 'streaming_backup.dart';
import '../security/app_cipher.dart';
import '../security/background_aes.dart';
import '../security/password_key.dart';
import 'backup_restore_data.dart';
import 'package:ez_core/ez_core.dart' show SequentialTaskQueue;

export 'backup_restore_data.dart';
export 'diary_restore.dart' show BackupRollbackException, DiaryChangedException;

class BackupService extends DiaryRepositories {
  BackupService({
    required super.memoryRepository,
    required super.shiftScheduleRepository,
    required super.accountRepository,
    super.recurrenceRepository,
    super.recurrenceExceptionRepository,
    super.financeRepository,
    super.toolDataRepository,
    super.shoppingListRepository,
    super.shoppingHiddenTemplateRepository,
    super.financeBudgetRepository,
    this.mediaCipher,
    this.transaction,
    this.journal,
    this.onRollbackFailed,
    this.protectedRepositories,
    this.onDataChanged,
  });

  static const format = 'ezhednevnik_v2_backup';
  static const version = 4;
  static const legacyVersion = 1;
  static const encryptedZipFormat = 'ezhednevnik_v2_encrypted_zip';
  static const streamingZipFormat = 'ezhednevnik_v2_streaming_zip';
  static const streamingZipVersion = 7;

  final AppCipher? mediaCipher;
  final RestoreJournal? journal;
  final void Function()? onRollbackFailed;
  final Future<void> Function(Future<void> Function())? transaction;
  final DiaryRepositories Function(AppCipher)? protectedRepositories;
  final void Function()? onDataChanged;

  final _operations = SequentialTaskQueue();

  Future<String> createBackupJson() => _operations.add(() async {
        final data = await readRecords();
        final mediaFiles =
            await collectBackupMedia(data.mediaReferences, cipher: mediaCipher);
        return const JsonEncoder.withIndent('  ').convert({
          'format': format,
          'version': version,
          'exportedAt': DateTime.now().toIso8601String(),
          ...data.toPayload(),
          'mediaFiles': mediaFiles,
        });
      });

  Future<Uint8List> createEncryptedBackupZip(String password) async {
    final salt = _randomBytes(16);
    final nonce = _randomBytes(12);
    final box = await aesGcmSeal(
      utf8.encode(await createBackupJson()),
      key: await derivePasswordKey(password, salt),
      nonce: nonce,
    );

    final archive = Archive()
      ..addFile(
        ArchiveFile.string(
          'manifest.json',
          jsonEncode({
            'format': encryptedZipFormat,
            'version': 1,
            'kdf': 'pbkdf2-hmac-sha256',
            'iterations': passwordKeyIterations,
            'cipher': 'aes-256-gcm',
            'salt': base64Encode(salt),
            'nonce': base64Encode(nonce),
            'mac': base64Encode(box.mac.bytes),
          }),
        ),
      )
      ..addFile(ArchiveFile.bytes('payload.bin', box.cipherText));

    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  Future<String?> createStreamingBackupFile(
    String password, {
    String? temporaryRoot,
  }) =>
      _operations.add(() async {
        return createStreamingBackup(
          password: password,
          format: streamingZipFormat,
          version: streamingZipVersion,
          data: await readRecords(),
          temporaryRoot: temporaryRoot,
          mediaCipher: mediaCipher,
        );
      });

  Future<void> deleteTemporaryBackup(String path) {
    return deleteStreamingBackup(path);
  }

  Future<BackupRestoreData> parseBackupBytes(
    List<int> bytes, {
    String? password,
  }) async {
    if (_looksLikeZip(bytes)) {
      if (password == null || password.isEmpty) {
        throw const BackupPasswordException('Backup password is required');
      }
      final streaming = await _tryParseStreamingZip(bytes, password);
      if (streaming != null) return streaming;
      return parseBackupJson(await _decryptBackupZip(bytes, password));
    }
    return parseBackupJson(utf8.decode(bytes));
  }

  /// Заменяет данные данными копии и проверяет, что они записались.
  ///
  /// Файлы копии ложатся первыми: запись не должна ссылаться на то, чего ещё
  /// нет. Если восстановление сорвалось, возвращаются прежние данные и
  /// уходят файлы, которых до него здесь не было.
  Future<void> restore(BackupRestoreData data, {BackupRestoreData? expected}) =>
      _operations.add(() async {
        // Блокировка сразу уничтожает ключ сеанса. Для уже подтверждённого
        // восстановления до конца проверки или отката нужен собственный ключ.
        final open = protectedRepositories;
        final key = open == null
            ? null
            : AppCipher.fromKeyBytes(mediaCipher!.exportKeyBytes());
        try {
          await DiaryRestore(journal: journal, transaction: transaction)
              .replace(
                  data, key == null ? this : open!(key), key ?? mediaCipher,
                  expected: expected);
        } on BackupRollbackException {
          onRollbackFailed?.call();
          rethrow;
        } finally {
          key?.destroy();
        }
        onDataChanged?.call();
      });

  Future<BackupRestoreData?> _tryParseStreamingZip(
    List<int> bytes,
    String password,
  ) async {
    final unencryptedArchive = ZipDecoder().decodeBytes(bytes);
    final unencryptedManifest = _readManifest(unencryptedArchive);
    if (unencryptedManifest != null &&
        unencryptedManifest['format'] == streamingZipFormat &&
        unencryptedManifest['version'] is int &&
        (unencryptedManifest['version'] == streamingZipVersion ||
            unencryptedManifest['version'] == 6 ||
            unencryptedManifest['version'] == 5)) {
      return _parseGcmStreamingZip(
        unencryptedArchive,
        unencryptedManifest,
        password,
      );
    }

    late final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes, password: password);
    } on Object {
      return null;
    }
    final manifest = _readManifest(archive);
    if (manifest == null) return null;
    final manifestVersion = manifest['version'];
    if (manifestVersion is! int ||
        manifest['format'] != streamingZipFormat ||
        (manifestVersion != 4 && manifestVersion != 3)) {
      return null;
    }
    return _parseStreamingData(archive, manifest, version: manifestVersion);
  }

  Map<String, Object?>? _readManifest(Archive archive) {
    final manifestFile = archive.findFile('manifest.json');
    if (manifestFile == null) return null;
    try {
      return Map<String, Object?>.from(
        jsonDecode(utf8.decode(manifestFile.content as List<int>)) as Map,
      );
    } on Object {
      return null;
    }
  }

  Future<BackupRestoreData> _parseGcmStreamingZip(
    Archive archive,
    Map<String, Object?> manifest,
    String password,
  ) async {
    if (manifest['kdf'] != 'pbkdf2-hmac-sha256' ||
        manifest['cipher'] != 'aes-256-gcm' ||
        manifest['iterations'] != passwordKeyIterations) {
      throw const FormatException('Unsupported backup encryption');
    }
    final payloadFile = archive.findFile('payload.bin');
    if (payloadFile == null) {
      throw const FormatException('Invalid backup archive');
    }
    final key = await derivePasswordKey(
      password,
      base64Decode(manifest['salt'] as String),
    );
    late final List<int> clearBytes;
    try {
      clearBytes = await aesGcmOpen(
        SecretBox(
          payloadFile.content as List<int>,
          nonce: base64Decode(manifest['payloadNonce'] as String),
          mac: Mac(base64Decode(manifest['payloadMac'] as String)),
        ),
        key: key,
      );
    } on SecretBoxAuthenticationError {
      throw const BackupPasswordException('Invalid backup password');
    }
    final payload = Map<String, Object?>.from(
      jsonDecode(utf8.decode(clearBytes)) as Map,
    );
    try {
      return await _parseStreamingData(archive, payload,
          version: manifest['version'] as int, encryptionKey: key);
    } on SecretBoxAuthenticationError {
      throw const FormatException('Damaged backup attachment');
    }
  }

  Future<BackupRestoreData> _parseStreamingData(
    Archive archive,
    Map<String, Object?> manifest, {
    List<int>? encryptionKey,
    required int version,
  }) async {
    checkBackupSections(manifest, version: version, streaming: true);
    final files = <String, List<int>>{
      for (final file in archive.files)
        if (file.isFile) file.name: file.content as List<int>,
    };
    final media = await readStreamingBackupMedia(
      mediaEntries: manifest['mediaEntries'] as List<dynamic>? ?? const [],
      archiveFiles: files,
      encryptionKey: encryptionKey,
    );
    return BackupRestoreData.fromPayload(manifest, media: media)
      ..checkIdentifiers();
  }

  Future<BackupRestoreData> parseBackupJson(String raw) async {
    final decoded = jsonDecode(raw) as Map<String, Object?>;
    final backupVersion = decoded['version'];
    if (backupVersion is! int ||
        decoded['format'] != format ||
        (backupVersion != version &&
            backupVersion != 2 &&
            backupVersion != 3 &&
            backupVersion != legacyVersion)) {
      throw const FormatException('Unsupported backup file');
    }
    checkBackupSections(decoded, version: backupVersion, streaming: false);
    return BackupRestoreData.fromPayload(
      decoded,
      legacy: backupVersion == legacyVersion,
      media: readJsonBackupMedia(
        decoded['mediaFiles'] as List<dynamic>? ?? const [],
      ),
    )..checkIdentifiers();
  }

  Future<String> _decryptBackupZip(List<int> bytes, String password) async {
    late final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw const FormatException('Invalid backup archive');
    }
    final manifestFile = archive.findFile('manifest.json');
    final payloadFile = archive.findFile('payload.bin');
    if (manifestFile == null) {
      throw const FormatException('Invalid backup archive');
    }
    if (payloadFile == null) {
      throw const BackupPasswordException('Invalid backup password');
    }

    final manifest = jsonDecode(utf8.decode(manifestFile.content as List<int>))
        as Map<String, Object?>;
    if (manifest['format'] != encryptedZipFormat) {
      throw const FormatException('Invalid backup archive');
    }

    final salt = base64Decode(manifest['salt'] as String);
    final nonce = base64Decode(manifest['nonce'] as String);
    final mac = Mac(base64Decode(manifest['mac'] as String));
    final key = await derivePasswordKey(password, salt);

    try {
      final clearBytes = await aesGcmOpen(
        SecretBox(payloadFile.content as List<int>, nonce: nonce, mac: mac),
        key: key,
      );
      return utf8.decode(clearBytes);
    } catch (_) {
      throw const BackupPasswordException('Invalid backup password');
    }
  }

  List<int> _randomBytes(int length) {
    final random = Random.secure();
    return List<int>.generate(length, (_) => random.nextInt(256));
  }

  bool _looksLikeZip(List<int> bytes) {
    return bytes.length >= 4 &&
        bytes[0] == 0x50 &&
        bytes[1] == 0x4B &&
        bytes[2] == 0x03 &&
        bytes[3] == 0x04;
  }
}

class BackupPasswordException extends FormatException {
  const BackupPasswordException([super.message]);
}
