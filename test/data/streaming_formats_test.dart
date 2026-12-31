import 'dart:convert';
import 'dart:math';

import 'package:archive/archive.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_data/src/security/background_aes.dart';
import 'package:ez_data/src/security/password_key.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/backup_test_support.dart';

void main() {
  final date = DateTime.utc(2026, 1, 1);
  const password = 'test-archive';
  final service = BackupService(
    memoryRepository: FakeMemoryRepository([memoryItem('diary', date)]),
    accountRepository: FakeAccountRepository([account('current', date)]),
    shiftScheduleRepository: FakeShiftRepository([]),
    financeRepository: FakeFinanceRepository([financeEntry('fee', date)]),
  );

  // Each historical writer had a different set of mandatory sections.
  Map<String, Object?> content(int version) => {
        'memoryItems': [memoryItem('note', date).toJson()],
        'shiftSchedules': [],
        'accounts': [account('other', date).toJson()],
        if (version >= 4) ...{
          'recurrenceSeries': [],
          'recurrenceExceptions': []
        },
        if (version >= 6)
          'financeEntries': [financeEntry('payment', date).toJson()],
        if (version >= 7) 'toolData': BackupRestoreData.empty.toolData.toJson(),
        'mediaEntries': [],
      };

  Future<List<int>> zip(int version, Map<String, Object?> payload) async {
    final header = <String, Object?>{
      'format': BackupService.streamingZipFormat,
      'version': version,
    };
    final archive = Archive();
    if (version < 5) {
      archive.addFile(ArchiveFile.string(
          'manifest.json', jsonEncode({...header, ...payload})));
      return ZipEncoder(password: password).encode(archive);
    }
    final random = Random.secure();
    List<int> bytes(int n) => List.generate(n, (_) => random.nextInt(256));
    final salt = bytes(16);
    final nonce = bytes(12);
    final box = await aesGcmSeal(utf8.encode(jsonEncode(payload)),
        key: await derivePasswordKey(password, salt), nonce: nonce);
    archive
      ..addFile(ArchiveFile.string(
          'manifest.json',
          jsonEncode({
            ...header,
            'kdf': 'pbkdf2-hmac-sha256',
            'iterations': passwordKeyIterations,
            'cipher': 'aes-256-gcm',
            'salt': base64Encode(salt),
            'payloadNonce': base64Encode(nonce),
            'payloadMac': base64Encode(box.mac.bytes),
          })))
      ..addFile(
          ArchiveFile('payload.bin', box.cipherText.length, box.cipherText));
    return ZipEncoder().encode(archive);
  }

  for (var version = 3; version <= 7; version++) {
    test('ZIP $version with exactly its historical sections opens', () async {
      final raw = await zip(version, content(version));
      final data = await service.parseBackupBytes(raw, password: password);
      expect(data.accounts.single.id, 'other');
      expect(data.memoryItems.single.id, 'note');
      expect(data.financeEntries, hasLength(version >= 6 ? 1 : 0));
      await expectLater(service.parseBackupBytes(raw, password: 'different'),
          throwsA(isA<BackupPasswordException>()));
    });
  }

  for (final (version, key) in [
    (3, 'accounts'),
    (4, 'recurrenceExceptions'),
    (5, 'mediaEntries'),
    (6, 'financeEntries'),
    (7, 'toolData')
  ]) {
    test('ZIP $version without $key is rejected before any replacement',
        () async {
      final before = await service.readRecords();
      final raw = await zip(version, content(version)..remove(key));
      await expectLater(service.parseBackupBytes(raw, password: password),
          throwsFormatException);
      expect(before.hasSameRecords(await service.readRecords()), isTrue);
    });
  }
}
