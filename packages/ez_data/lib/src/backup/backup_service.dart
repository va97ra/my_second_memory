import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cryptography/cryptography.dart';

import '../accounts/account_repository.dart';
import '../finance/finance_repository.dart';
import 'package:ez_domain/ez_domain.dart';
import '../memory/memory_repository.dart';
import '../recurrence/recurrence_repository.dart';
import '../recurrence/recurrence_exception_repository.dart';
import '../shifts/shift_schedule_repository.dart';
import '../shopping/shopping_hidden_template_repository.dart';
import '../shopping/shopping_list_repository.dart';
import '../tools/tool_data_repository.dart';
import 'backup_media_file.dart';
import 'backup_media_store.dart';
import 'streaming_backup.dart';
import '../security/background_aes.dart';
import '../security/password_key.dart';

class BackupService {
  const BackupService({
    required this.memoryRepository,
    required this.shiftScheduleRepository,
    required this.accountRepository,
    this.recurrenceRepository,
    this.recurrenceExceptionRepository,
    this.financeRepository,
    this.toolDataRepository,
    this.shoppingListRepository,
    this.shoppingHiddenTemplateRepository,
  });

  static const format = 'ezhednevnik_v2_backup';
  static const version = 4;
  static const legacyVersion = 1;
  static const encryptedZipFormat = 'ezhednevnik_v2_encrypted_zip';
  static const streamingZipFormat = 'ezhednevnik_v2_streaming_zip';
  static const streamingZipVersion = 7;

  final MemoryRepository memoryRepository;
  final ShiftScheduleRepository shiftScheduleRepository;
  final AccountRepository accountRepository;
  final RecurrenceRepository? recurrenceRepository;
  final RecurrenceExceptionRepository? recurrenceExceptionRepository;
  final FinanceRepository? financeRepository;
  final ToolDataRepository? toolDataRepository;
  final ShoppingListRepository? shoppingListRepository;
  final ShoppingHiddenTemplateRepository? shoppingHiddenTemplateRepository;

  Future<String> createBackupJson() async {
    final memoryItems = await memoryRepository.loadAll();
    final shiftSchedules = await shiftScheduleRepository.loadSchedules();
    final accounts = await accountRepository.loadAccounts();
    final recurrenceSeries = await recurrenceRepository?.loadAll() ?? const [];
    final recurrenceExceptions =
        await recurrenceExceptionRepository?.loadAll() ?? const [];
    final financeEntries = await financeRepository?.loadAll() ?? const [];
    final toolData =
        await toolDataRepository?.load() ?? const ToolDataSnapshot();
    final shoppingLists = await shoppingListRepository?.loadLists() ?? const [];
    final hiddenTemplates =
        await shoppingHiddenTemplateRepository?.loadHidden() ?? const [];
    final mediaFiles = await collectBackupMedia(mediaReferencesOf(
      items: memoryItems,
      series: recurrenceSeries,
      exceptions: recurrenceExceptions,
    ));

    return const JsonEncoder.withIndent('  ').convert({
      'format': format,
      'version': version,
      'exportedAt': DateTime.now().toIso8601String(),
      'memoryItems': memoryItems.map((item) => item.toJson()).toList(),
      'shiftSchedules': shiftSchedules.map((item) => item.toJson()).toList(),
      'accounts': accounts.map((item) => item.toJson()).toList(),
      'recurrenceSeries':
          recurrenceSeries.map((item) => item.toJson()).toList(),
      'recurrenceExceptions':
          recurrenceExceptions.map((item) => item.toJson()).toList(),
      'financeEntries': financeEntries.map((item) => item.toJson()).toList(),
      'toolData': toolData.toJson(),
      'shoppingLists': [for (final list in shoppingLists) list.toJson()],
      'shoppingHiddenTemplates': [
        for (final template in hiddenTemplates) template.toJson(),
      ],
      'mediaFiles': mediaFiles,
    });
  }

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
  }) async {
    return createStreamingBackup(
      password: password,
      format: streamingZipFormat,
      version: streamingZipVersion,
      memoryItems: await memoryRepository.loadAll(),
      shiftSchedules: await shiftScheduleRepository.loadSchedules(),
      accounts: await accountRepository.loadAccounts(),
      recurrenceSeries: await recurrenceRepository?.loadAll() ?? const [],
      recurrenceExceptions:
          await recurrenceExceptionRepository?.loadAll() ?? const [],
      financeEntries: await financeRepository?.loadAll() ?? const [],
      toolData: await toolDataRepository?.load() ?? const ToolDataSnapshot(),
      shoppingLists: await shoppingListRepository?.loadLists() ?? const [],
      shoppingHiddenTemplates:
          await shoppingHiddenTemplateRepository?.loadHidden() ?? const [],
      temporaryRoot: temporaryRoot,
    );
  }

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
  Future<void> restore(BackupRestoreData data) async {
    final previous = await _readCurrentData();
    final addedMedia = await writeBackupMedia(data.media);
    try {
      await _writeData(data);
      final restored = await _readCurrentData();
      if (!_sameData(restored, data)) {
        throw StateError('Backup verification failed');
      }
    } on Object catch (error, stackTrace) {
      // Preserve the original failure. The UI never reports success unless
      // every repository was written and then read back successfully.
      try {
        await _writeData(previous);
      } on Object {
        // Reported through the original failure below.
      }
      try {
        await removeBackupMedia(addedMedia);
      } on Object {
        // A leftover file is harmless; the original failure matters more.
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<BackupRestoreData> _readCurrentData() async {
    return BackupRestoreData(
      memoryItems: await memoryRepository.loadAll(),
      shiftSchedules: await shiftScheduleRepository.loadSchedules(),
      accounts: await accountRepository.loadAccounts(),
      recurrenceSeries: await recurrenceRepository?.loadAll() ?? const [],
      recurrenceExceptions:
          await recurrenceExceptionRepository?.loadAll() ?? const [],
      financeEntries: await financeRepository?.loadAll() ?? const [],
      toolData: await toolDataRepository?.load() ?? const ToolDataSnapshot(),
      shoppingLists: await shoppingListRepository?.loadLists() ?? const [],
      shoppingHiddenTemplates:
          await shoppingHiddenTemplateRepository?.loadHidden() ?? const [],
    );
  }

  Future<void> _writeData(BackupRestoreData data) async {
    if (recurrenceRepository == null && data.recurrenceSeries.isNotEmpty) {
      throw StateError('Recurrence repository is unavailable');
    }
    if (recurrenceExceptionRepository == null &&
        data.recurrenceExceptions.isNotEmpty) {
      throw StateError('Recurrence exception repository is unavailable');
    }
    if (financeRepository == null && data.financeEntries.isNotEmpty) {
      throw StateError('Finance repository is unavailable');
    }
    if (toolDataRepository == null && data.toolData.calculations.isNotEmpty) {
      throw StateError('Tool data repository is unavailable');
    }
    if (shoppingListRepository == null && data.shoppingLists.isNotEmpty) {
      throw StateError('Shopping list repository is unavailable');
    }

    await memoryRepository.replaceAll(data.memoryItems);
    await shiftScheduleRepository.saveSchedules(data.shiftSchedules);
    await accountRepository.saveAccounts(data.accounts);
    await recurrenceExceptionRepository?.replaceAll(
      data.recurrenceExceptions,
    );
    await recurrenceRepository?.replaceAll(data.recurrenceSeries);
    await financeRepository?.replaceAll(data.financeEntries);
    await toolDataRepository?.replaceAll(data.toolData);
    await shoppingListRepository?.saveLists(data.shoppingLists);
    await shoppingHiddenTemplateRepository
        ?.saveHidden(data.shoppingHiddenTemplates);
  }

  bool _sameData(BackupRestoreData first, BackupRestoreData second) {
    return _sameJsonList(
          first.memoryItems.map((item) => item.toJson()),
          second.memoryItems.map((item) => item.toJson()),
        ) &&
        _sameJsonList(
          first.shiftSchedules.map((item) => item.toJson()),
          second.shiftSchedules.map((item) => item.toJson()),
        ) &&
        _sameJsonList(
          first.accounts.map((item) => item.toJson()),
          second.accounts.map((item) => item.toJson()),
        ) &&
        _sameJsonList(
          first.recurrenceSeries.map((item) => item.toJson()),
          second.recurrenceSeries.map((item) => item.toJson()),
        ) &&
        _sameJsonList(
          first.recurrenceExceptions.map((item) => item.toJson()),
          second.recurrenceExceptions.map((item) => item.toJson()),
        ) &&
        _sameJsonList(
          first.financeEntries.map((item) => item.toJson()),
          second.financeEntries.map((item) => item.toJson()),
        ) &&
        jsonEncode(first.toolData.toJson()) ==
            jsonEncode(second.toolData.toJson()) &&
        _sameJsonList(
          first.shoppingLists.map((list) => list.toJson()),
          second.shoppingLists.map((list) => list.toJson()),
        ) &&
        _sameJsonList(
          first.shoppingHiddenTemplates.map((item) => item.toJson()),
          second.shoppingHiddenTemplates.map((item) => item.toJson()),
        );
  }

  bool _sameJsonList(
    Iterable<Map<String, Object?>> first,
    Iterable<Map<String, Object?>> second,
  ) {
    final firstJson = first.map(jsonEncode).toList()..sort();
    final secondJson = second.map(jsonEncode).toList()..sort();
    if (firstJson.length != secondJson.length) return false;
    for (var index = 0; index < firstJson.length; index++) {
      if (firstJson[index] != secondJson[index]) return false;
    }
    return true;
  }

  Future<BackupRestoreData?> _tryParseStreamingZip(
    List<int> bytes,
    String password,
  ) async {
    final unencryptedArchive = ZipDecoder().decodeBytes(bytes);
    final unencryptedManifest = _readManifest(unencryptedArchive);
    if (unencryptedManifest != null &&
        unencryptedManifest['format'] == streamingZipFormat &&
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
    if (manifest['format'] != streamingZipFormat ||
        (manifestVersion != 4 && manifestVersion != 3)) {
      return null;
    }
    return _parseStreamingData(archive, manifest);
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
    late final Map<String, Object?> payload;
    try {
      final clearBytes = await aesGcmOpen(
        SecretBox(
          payloadFile.content as List<int>,
          nonce: base64Decode(manifest['payloadNonce'] as String),
          mac: Mac(base64Decode(manifest['payloadMac'] as String)),
        ),
        key: key,
      );
      payload = Map<String, Object?>.from(
        jsonDecode(utf8.decode(clearBytes)) as Map,
      );
      return await _parseStreamingData(
        archive,
        payload,
        encryptionKey: key,
      );
    } on BackupPasswordException {
      rethrow;
    } on Object {
      throw const BackupPasswordException('Invalid backup password');
    }
  }

  Future<BackupRestoreData> _parseStreamingData(
    Archive archive,
    Map<String, Object?> manifest, {
    List<int>? encryptionKey,
  }) async {
    final items = (manifest['memoryItems'] as List<dynamic>? ?? const [])
        .map((entry) => MemoryItem.fromJson(
              Map<String, Object?>.from(entry as Map),
            ))
        .toList();
    final files = <String, List<int>>{
      for (final file in archive.files)
        if (file.isFile) file.name: file.content as List<int>,
    };
    final media = await readStreamingBackupMedia(
      mediaEntries: manifest['mediaEntries'] as List<dynamic>? ?? const [],
      archiveFiles: files,
      encryptionKey: encryptionKey,
    );
    final shifts =
        (manifest['shiftSchedules'] as List<dynamic>? ?? const []).map((entry) {
      return ShiftSchedule.fromJson(Map<String, Object?>.from(entry as Map));
    }).toList();
    final accounts =
        (manifest['accounts'] as List<dynamic>? ?? const []).map((entry) {
      return AccountItem.fromJson(Map<String, Object?>.from(entry as Map));
    }).toList();
    final recurrenceSeries =
        (manifest['recurrenceSeries'] as List<dynamic>? ?? const [])
            .map((entry) {
      return RecurrenceSeries.fromJson(
        Map<String, Object?>.from(entry as Map),
      );
    }).toList();
    final recurrenceExceptions =
        (manifest['recurrenceExceptions'] as List<dynamic>? ?? const [])
            .map((entry) => RecurrenceOccurrenceException.fromJson(
                  Map<String, Object?>.from(entry as Map),
                ))
            .toList();
    final financeEntries =
        (manifest['financeEntries'] as List<dynamic>? ?? const [])
            .map((entry) => FinanceEntry.fromJson(
                  Map<String, Object?>.from(entry as Map),
                ))
            .toList();
    final toolData = ToolDataSnapshot.fromJson(
      Map<String, Object?>.from(manifest['toolData'] as Map? ?? const {}),
    );
    return BackupRestoreData(
      memoryItems: items,
      shiftSchedules: shifts,
      accounts: accounts,
      recurrenceSeries: recurrenceSeries,
      recurrenceExceptions: recurrenceExceptions,
      financeEntries: financeEntries,
      toolData: toolData,
      shoppingLists: _shoppingLists(manifest['shoppingLists']),
      shoppingHiddenTemplates:
          _hiddenTemplates(manifest['shoppingHiddenTemplates']),
      media: media,
    );
  }

  Future<BackupRestoreData> parseBackupJson(String raw) async {
    final decoded = jsonDecode(raw) as Map<String, Object?>;
    final backupVersion = decoded['version'];
    if (decoded['format'] != format ||
        (backupVersion != version &&
            backupVersion != 2 &&
            backupVersion != 3 &&
            backupVersion != legacyVersion)) {
      throw const FormatException('Unsupported backup file');
    }

    final memoryItems =
        (decoded['memoryItems'] as List<dynamic>? ?? const []).map((entry) {
      return MemoryItem.fromJson(Map<String, Object?>.from(entry as Map));
    }).toList();
    final shiftSchedules =
        (decoded['shiftSchedules'] as List<dynamic>? ?? const []).map((entry) {
      return ShiftSchedule.fromJson(Map<String, Object?>.from(entry as Map));
    }).toList();
    final accounts =
        (decoded['accounts'] as List<dynamic>? ?? const []).map((entry) {
      return AccountItem.fromJson(Map<String, Object?>.from(entry as Map));
    }).toList();
    final recurrenceSeries =
        (decoded['recurrenceSeries'] as List<dynamic>? ?? const [])
            .map((entry) {
      return RecurrenceSeries.fromJson(
        Map<String, Object?>.from(entry as Map),
      );
    }).toList();
    final recurrenceExceptions =
        (decoded['recurrenceExceptions'] as List<dynamic>? ?? const [])
            .map((entry) => RecurrenceOccurrenceException.fromJson(
                  Map<String, Object?>.from(entry as Map),
                ))
            .toList();
    final financeEntries =
        (decoded['financeEntries'] as List<dynamic>? ?? const []).map((entry) {
      return FinanceEntry.fromJson(Map<String, Object?>.from(entry as Map));
    }).toList();
    final toolData = ToolDataSnapshot.fromJson(
      Map<String, Object?>.from(decoded['toolData'] as Map? ?? const {}),
    );

    return BackupRestoreData(
      memoryItems: memoryItems,
      shiftSchedules: shiftSchedules,
      accounts: accounts,
      recurrenceSeries: recurrenceSeries,
      recurrenceExceptions: recurrenceExceptions,
      financeEntries: financeEntries,
      toolData: toolData,
      shoppingLists: _shoppingLists(decoded['shoppingLists']),
      shoppingHiddenTemplates:
          _hiddenTemplates(decoded['shoppingHiddenTemplates']),
      media: readJsonBackupMedia(
        decoded['mediaFiles'] as List<dynamic>? ?? const [],
      ),
    );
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

class BackupRestoreData {
  const BackupRestoreData({
    required this.memoryItems,
    required this.shiftSchedules,
    required this.accounts,
    this.recurrenceSeries = const [],
    this.recurrenceExceptions = const [],
    this.financeEntries = const [],
    this.toolData = const ToolDataSnapshot(),
    this.shoppingLists = const [],
    this.shoppingHiddenTemplates = const [],
    this.media = const [],
  });

  final List<MemoryItem> memoryItems;
  final List<ShiftSchedule> shiftSchedules;
  final List<AccountItem> accounts;
  final List<RecurrenceSeries> recurrenceSeries;
  final List<RecurrenceOccurrenceException> recurrenceExceptions;
  final List<FinanceEntry> financeEntries;
  final ToolDataSnapshot toolData;

  /// Закупки. Копия, снятая до них, их не содержит — тогда список пуст.
  final List<ShoppingList> shoppingLists;

  /// Убранные заготовки; в копиях до них — пусто.
  final List<ShoppingHiddenTemplate> shoppingHiddenTemplates;

  /// Вложения копии. На диск ложатся только в [BackupService.restore].
  final List<BackupMediaFile> media;
}

List<ShoppingList> _shoppingLists(Object? raw) => [
      for (final entry in raw as List<dynamic>? ?? const [])
        ShoppingList.fromJson(Map<String, Object?>.from(entry as Map)),
    ];

List<ShoppingHiddenTemplate> _hiddenTemplates(Object? raw) => [
      for (final entry in raw as List<dynamic>? ?? const [])
        ShoppingHiddenTemplate.fromJson(
          Map<String, Object?>.from(entry as Map),
        ),
    ];
