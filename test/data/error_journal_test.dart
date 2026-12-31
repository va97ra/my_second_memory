import 'dart:io';

import 'package:ez_data/ez_data.dart';
import 'package:flutter_test/flutter_test.dart';

/// Необработанные ошибки ложатся в местный журнал, а он не растёт без края.
void main() {
  late Directory directory;

  setUp(() => directory = Directory.systemTemp.createTempSync('journal'));
  tearDown(() => directory.deleteSync(recursive: true));

  test('errors are written one after another', () async {
    final journal = ErrorJournal(directory: directory.path);

    await journal.record(
      StateError('первая'),
      StackTrace.current,
      at: DateTime(2026, 11, 12, 9),
    );
    await journal.record(
      const FormatException('вторая'),
      null,
      at: DateTime(2026, 11, 12, 10),
    );

    final text = await journal.read();
    expect(text, contains('=== 2026-11-12T09:00:00.000 ==='));
    expect(text, contains('StateError'));
    expect(text, isNot(contains('первая')));
    expect(text, contains('FormatException'));
    expect(
        text.indexOf('StateError'), lessThan(text.indexOf('FormatException')));
  });

  test('private text is discarded and only recent entries are retained',
      () async {
    final journal = ErrorJournal(directory: directory.path, maxBytes: 450);

    for (var index = 0; index < 40; index++) {
      await journal.record(StateError('ошибка $index ${'x' * 1000}'), null,
          at: DateTime.utc(2026, 1, 1, 1, 1, index));
    }

    final text = await journal.read();
    expect(text.length, lessThanOrEqualTo(450));
    expect(text, contains('01:01:39.000Z'));
    expect(text, isNot(contains('01:01:00.000Z')));
    expect(text, isNot(contains('x' * 400)));
    expect(text, startsWith('=== '));
    final file = File('${directory.path}/${ErrorJournal.fileName}');
    expect(await file.length(), lessThanOrEqualTo(450));
    expect(await ErrorJournal(directory: directory.path, maxBytes: 450).read(),
        text);
  });

  test('neither private error text nor storage paths enter the journal',
      () async {
    final journal = ErrorJournal(directory: directory.path);
    final trace = StackTrace.fromString(
        '#0      write (package:ez_data/src/backup/diary_restore.dart:30:17)\n'
        '#1      launch (file:///Users/private-user/private-file.dart:1:1)\n'
        'password: example-private-value, https://example.invalid/?auth=secret');
    await journal.record(
        const FormatException('private-note', 'private-login'), trace);
    for (final report in [
      await journal.read(),
      await File('${directory.path}/${ErrorJournal.fileName}').readAsString()
    ]) {
      for (final detail in [
        'private-',
        'example.invalid',
        'auth=',
        'password:',
        'secret'
      ]) {
        expect(report, isNot(contains(detail)));
      }
      expect(report, contains('diary_restore.dart:30:17'));
    }
  });

  test('reading waits for all queued entries', () async {
    final journal = ErrorJournal(directory: directory.path);
    final pending = [
      for (var i = 0; i < 10; i++)
        journal.record(StateError('private-$i'), null,
            at: DateTime.utc(2026, 1, 1, 0, 0, i))
    ];
    final text = await journal.read();
    await Future.wait(pending);
    expect(RegExp('StateError').allMatches(text), hasLength(10));
  });

  test('legacy logs retain the date but never export their raw text', () async {
    await File('${directory.path}/error_journal.log').writeAsString(
        '=== 2026-11-01T19:30:10.000 ===\nStateError\nBad state: private-login\n'
        '#0      save (file:///Users/private-user/file.dart:35:3)\n');
    final report = await ErrorJournal(directory: directory.path).read();
    expect(report, contains('2026-11-01T19:30:10.000'));
    expect(report, isNot(contains('private-')));
  });

  test(
      'the export keeps technical context after restart and ignores a corrupt tail',
      () async {
    final journal = ErrorJournal(directory: directory.path)
      ..build = const JournalBuild(version: '1.3.0+18', androidApi: 34);
    final at = DateTime.utc(2026, 1, 1);
    await journal.record(ProcessFailure.notResponding, null,
        area: ErrorArea.android, at: at);
    final file = File('${directory.path}/${ErrorJournal.fileName}');
    await file.writeAsBytes([...('private-tail\n').codeUnits, 0xff],
        mode: FileMode.append);
    final next = ErrorJournal(directory: directory.path)..build = journal.build;
    await next.record(ProcessFailure.notResponding, null,
        area: ErrorArea.android, at: at);
    final text = await next.read();
    expect(text, contains('Android 34 app 1.3.0+18'));
    expect(text, isNot(contains('private-tail')));
    expect(RegExp('android notResponding').allMatches(text), hasLength(1));
    expect(await file.readAsString(), text);
  });

  test(
      'malformed metadata, user-supplied paths and thrown strings are excluded',
      () async {
    final journal = ErrorJournal(directory: directory.path)
      ..build = const JournalBuild(version: 'user-name', androidApi: 34);
    await journal.record(
        'private-value',
        StackTrace.fromString(
            '#0      foo (package:unknown/private.dart:5:23)\n'
            '#1      bar (package:ez_domain/src/../private.dart:5:23)\n'
            '#2      baz (package:ez_data/entry.dart:5:23) ?private=1'));
    final text = await journal.read();
    expect(text, isNot(contains('private')));
    expect(text, isNot(contains('user-name')));
  });

  test(
      'a logging failure does not swallow the original error or stop later writes',
      () async {
    final target = Directory('${directory.path}/missing');
    final journal = ErrorJournal(directory: target.path);
    final failure = StateError('secret');
    await expectLater(
        journal.observe(ErrorArea.save, () async => throw failure),
        throwsA(same(failure)));
    await journal.read();
    await target.create();
    await journal.record(failure, null, area: ErrorArea.backupImport);
    final text = await journal.read();
    expect(text, contains('backupImport StateError'));
    expect(text, isNot(contains('secret')));
    expect(await journal.observe(ErrorArea.save, () async => 42), 42);
  });

  test('an empty journal reads as empty', () async {
    expect(await ErrorJournal(directory: directory.path).read(), isEmpty);
  });
}
