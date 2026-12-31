import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/backup_test_support.dart';

void main() {
  late Directory root;
  late AppCipher source;
  late AppCipher target;
  final note = memoryItem('n', DateTime(2026)).copyWith(
    imagePaths: const ['image_old.jpg'],
    voiceNotes: const [
      VoiceNote(reference: 'voice_old.m4a', durationSeconds: 3)
    ],
  );
  final files = {
    'image_old.jpg': [1, 2, 3],
    'voice_old.m4a': [4, 5, 6]
  };

  BackupService service(AppCipher? key, {bool empty = false}) => BackupService(
        memoryRepository: FakeMemoryRepository(empty ? [] : [note]),
        accountRepository: FakeAccountRepository(const []),
        shiftScheduleRepository: FakeShiftRepository(const []),
        mediaCipher: key,
      );

  setUp(() async {
    root = await Directory.systemTemp.createTemp('diary_media_');
    MediaStorage.debugRoot = root.path;
    source = AppCipher.fromKeyBytes(List.filled(32, 3));
    target = AppCipher.fromKeyBytes(List.filled(32, 4));
    for (final entry in files.entries) {
      await MediaStorage()
          .writePlainBytes(entry.key, Uint8List.fromList(entry.value), source);
    }
  });
  tearDown(() async {
    MediaStorage.debugRoot = null;
    source.destroy();
    target.destroy();
    await root.delete(recursive: true);
  });

  Future<void> switchDevice() async {
    final other = await Directory(p.join(root.path, 'other')).create();
    MediaStorage.debugRoot = other.path;
  }

  for (final streaming in [false, true]) {
    for (final protected in [false, true]) {
      test('portable ZIP, streaming=$streaming, other device PIN=$protected',
          () async {
        final original = service(source);
        final bytes = streaming
            ? await File((await original.createStreamingBackupFile('archive',
                    temporaryRoot: root.path))!)
                .readAsBytes()
            : await original.createEncryptedBackupZip('archive');
        final key = protected ? target : null;
        await switchDevice();
        final other = service(key, empty: true);
        final data = await other.parseBackupBytes(bytes, password: 'archive');
        expect(data.media.map((m) => m.fileName), unorderedEquals(files.keys));
        await other.restore(data);
        await other.restore(data);
        expect((await other.memoryRepository.loadAll()).single.toJson(),
            note.toJson());
        for (final entry in files.entries) {
          expect(
              await MediaStorage().readPlainBytes(entry.key, key), entry.value);
          expect(
              File(MediaStorage.resolve(entry.key)).existsSync(), !protected);
          expect(
              File(MediaStorage.resolve(entry.key, encrypted: true))
                  .existsSync(),
              protected);
        }
      });
    }
  }

  test('a legacy device-bound file requires the original key before writing',
      () async {
    final old = BackupMediaFile(
        'image_old.jpg.ezm',
        await File(MediaStorage.resolve('image_old.jpg', encrypted: true))
            .readAsBytes());
    await switchDevice();
    final data = BackupRestoreData(
      memoryItems: [note.copyWith(voiceNotes: const [])],
      shiftSchedules: const [],
      accounts: const [],
      media: [old],
    );
    for (final key in [null, target]) {
      final other = service(key, empty: true);
      await expectLater(
          other.restore(data), throwsA(isA<BackupMediaKeyException>()));
      expect(await other.memoryRepository.loadAll(), isEmpty);
      expect(await MediaStorage().exists('image_old.jpg'), isFalse);
    }
    await service(source, empty: true).restore(data);
    expect(await MediaStorage().readPlainBytes('image_old.jpg', source),
        [1, 2, 3]);
  });

  test(
      'a name collision cannot overwrite an existing attachment or leave new files',
      () async {
    final other = service(source);
    final data = BackupRestoreData(
        memoryItems: const [],
        shiftSchedules: const [],
        accounts: const [],
        media: [
          BackupMediaFile('voice_added.m4a', [5]),
          BackupMediaFile('image_old.jpg', [9])
        ]);
    await expectLater(
        other.restore(data), throwsA(isA<BackupMediaConflictException>()));
    expect(await MediaStorage().readPlainBytes('image_old.jpg', source),
        [1, 2, 3]);
    expect(await MediaStorage().exists('voice_added.m4a'), isFalse);
    expect((await other.memoryRepository.loadAll()).single.id, 'n');
  });

  test('a ZIP missing one of its declared files is not a valid restore',
      () async {
    final original = service(source);
    final path = await original.createStreamingBackupFile('archive',
        temporaryRoot: root.path);
    final zip = ZipDecoder().decodeBytes(await File(path!).readAsBytes());
    final broken = Archive();
    for (final file in zip.files) {
      if (file.name != 'media/0.bin') broken.addFile(file);
    }
    await expectLater(
        original.parseBackupBytes(ZipEncoder().encode(broken),
            password: 'archive'),
        throwsA(isA<FormatException>().having(
            (e) => e is BackupPasswordException, 'wrong password', false)));
  });
  test('a header alone cannot replace the diary with empty lists', () async {
    final raw = jsonEncode(
        {'format': BackupService.format, 'version': BackupService.version});
    await expectLater(
        service(source).parseBackupJson(raw), throwsFormatException);
  });
}
