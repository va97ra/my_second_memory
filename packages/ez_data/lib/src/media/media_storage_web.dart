import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';

import '../security/app_cipher.dart';
import 'media_migration.dart';

class MediaStorage {
  static const encryptedExtension = '.ezm';

  /// В вебе файловой системы нет: снимок остаётся строкой внутри записи, и
  /// подставлять каталог некуда. Одноимённые методы существуют, чтобы общий
  /// код не знал, на какой он платформе.
  static Future<String> initialize() async => '';

  static set debugRoot(String? value) {}

  static String resolve(String reference, {bool encrypted = false}) =>
      reference;

  static String referenceFor(String path) => path;

  static bool isExternal(String value) => true;

  static Set<String> storedNames(Iterable<String> references) => const {};

  Future<String> saveImage(XFile file, AppCipher? atRest) async => file.path;

  Future<void> protectRecording(String reference, AppCipher? atRest) async {}

  Future<String> createVoicePath() async => '';

  Future<void> writePlainBytes(
    String reference,
    Uint8List bytes,
    AppCipher? atRest,
  ) async {}

  Future<bool> exists(String reference) async => true;

  Future<Uint8List> readPlainBytes(String reference, AppCipher? atRest) async =>
      Uint8List(0);

  Future<void> deleteOwnedFiles(
    Iterable<String> paths, {
    required Set<String> usedPaths,
  }) async {}

  Future<MediaMigration> stageEncryption(
    Iterable<String> paths,
    AppCipher cipher,
  ) async =>
      MediaMigration();

  Future<MediaMigration> stageDecryption(
    Iterable<String> paths,
    AppCipher cipher,
  ) async =>
      MediaMigration();

  Future<void> commitMigration(MediaMigration staged) async {}

  Future<void> rollbackMigration(MediaMigration staged) async {}

  Future<String> materializeAudio(String path, AppCipher? atRest) async => path;

  Future<void> deleteTemporaryAudio(String path) async {}
}
