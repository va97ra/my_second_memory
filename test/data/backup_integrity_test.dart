import 'dart:convert';

import 'package:ez_data/ez_data.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/backup_test_support.dart';

void main() {
  final date = DateTime.utc(2026, 1, 1);
  late BackupService service;

  setUp(() {
    service = BackupService(
      memoryRepository: FakeMemoryRepository([memoryItem('daily', date)]),
      accountRepository: FakeAccountRepository([account('mail', date)]),
      shiftScheduleRepository: FakeShiftRepository([]),
      financeRepository: FakeFinanceRepository([financeEntry('expense', date)]),
    );
  });

  Map<String, Object?> copy(int version) => {
        'format': BackupService.format,
        'version': version,
        ...BackupRestoreData.empty.toPayload(),
        'memoryItems': [memoryItem('other', date).toJson()],
        'accounts': [account('cloud', date).toJson()],
        'financeEntries': [financeEntry('old', date).toJson()],
        'mediaFiles': [],
      };

  for (final key in [
    'financeEntries',
    'accounts',
    'recurrenceSeries',
    'recurrenceExceptions',
    'shiftSchedules',
    'toolData',
    'shoppingLists',
    'mediaFiles'
  ]) {
    test(
        'an incomplete modern archive lacking $key never replaces a full diary',
        () async {
      final original = await service.readRecords();
      final raw = copy(4)..remove(key);
      await expectLater(
          service.parseBackupJson(jsonEncode(raw)), throwsFormatException);
      expect(original.hasSameRecords(await service.readRecords()), isTrue);
    });
  }
  for (final key in ['accounts', 'financeEntries']) {
    test('$key cannot contain duplicate identifiers', () async {
      final raw = copy(4);
      final list = raw[key] as List;
      list.add(list.first);
      await expectLater(
          service.parseBackupJson(jsonEncode(raw)), throwsFormatException);
    });
  }

  test('restore rejects duplicate accounts even outside the file picker',
      () async {
    final before = await service.readRecords();
    final item = account('duplicate', date);
    final broken = BackupRestoreData(
        memoryItems: const [],
        shiftSchedules: const [],
        accounts: [item, item]);
    await expectLater(service.restore(broken), throwsFormatException);
    expect(before.hasSameRecords(await service.readRecords()), isTrue);
  });

  test('another payment saved during preview cancels the replacement',
      () async {
    final before = await service.readRecords();
    final backup = await service.parseBackupJson(jsonEncode(copy(4)));
    await service.financeRepository!
        .replaceAll([financeEntry('new-payment', date)]);
    await expectLater(service.restore(backup, expected: before),
        throwsA(isA<DiaryChangedException>()));
    final saved = await service.readRecords();
    expect(saved.financeEntries.single.id, 'new-payment');
    expect(saved.accounts.single.id, 'mail');
    expect(saved.memoryItems.single.id, 'daily');
    await service.restore(backup, expected: saved);
    expect(backup.hasSameRecords(await service.readRecords()), isTrue);
  });

  test('JSON 3 had finances before saved tools or purchases', () async {
    final raw = copy(3)
      ..remove('toolData')
      ..remove('financeBudgets')
      ..remove('shoppingLists')
      ..remove('shoppingHiddenTemplates');
    final data = await service.parseBackupJson(jsonEncode(raw));
    expect(data.financeEntries.single.id, 'old');
    expect(data.accounts.single.id, 'cloud');
    raw.remove('financeEntries');
    await expectLater(
        service.parseBackupJson(jsonEncode(raw)), throwsFormatException);
  });

  test('early JSON 4 did not yet include shopping or budgets', () async {
    final raw = copy(4)
      ..remove('financeBudgets')
      ..remove('shoppingLists')
      ..remove('shoppingHiddenTemplates');
    final data = await service.parseBackupJson(jsonEncode(raw));
    expect(data.shoppingLists, isEmpty);
    expect(data.financeBudgets, isEmpty);
    expect(data.financeEntries.single.id, 'old');
  });

  test('a very old file without an account section is still supported',
      () async {
    final data = await service.parseBackupJson(jsonEncode({
      'format': BackupService.format,
      'version': 1,
      'memoryItems': [memoryItem('one', date).toJson()],
      'shiftSchedules': [],
      'mediaFiles': []
    }));
    expect(data.memoryItems.single.id, 'one');
    expect(data.accounts, isEmpty);
  });
}
