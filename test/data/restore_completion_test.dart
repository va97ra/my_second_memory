import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/backup_test_support.dart';
import '../support/test_restore_journal.dart';

class _AmbiguousRemoval extends TestRestoreJournal {
  bool failNextRead = false;
  bool deleteFirst = false;

  @override
  Future<void> remove() async {
    if (deleteFirst) await super.remove();
    failNextRead = true;
    throw StateError('Storage disconnected');
  }

  @override
  Future<String?> read() async {
    if (failNextRead) {
      failNextRead = false;
      throw StateError('Storage still unavailable');
    }
    return super.read();
  }
}

class _QuotaMemories extends FakeMemoryRepository {
  _QuotaMemories(super.items, this.accounts);
  final FakeAccountRepository accounts;
  @override
  Future<void> replaceAll(List<MemoryItem> items) async {
    if (items.isNotEmpty && accounts.accounts.isNotEmpty) {
      throw StateError('Browser storage full');
    }
    await super.replaceAll(items);
  }
}

void main() {
  final date = DateTime(2026, 12, 30);
  final before = BackupRestoreData(
      memoryItems: [memoryItem('original', date)],
      accounts: [],
      shiftSchedules: []);
  final incoming = BackupRestoreData(
      memoryItems: [],
      accounts: [account('imported', date)],
      shiftSchedules: []);

  for (final removed in [true, false]) {
    test(
        'no writes after an uncertain commit until recovery (removed=$removed)',
        () async {
      final journal = _AmbiguousRemoval()..deleteFirst = removed;
      var locked = false;
      final backup = BackupService(
        memoryRepository: FakeMemoryRepository(before.memoryItems),
        accountRepository: FakeAccountRepository([]),
        shiftScheduleRepository: FakeShiftRepository([]),
        journal: journal,
        onRollbackFailed: () => locked = true,
      );
      await expectLater(
          backup.restore(incoming), throwsA(isA<BackupRollbackException>()));
      expect(locked, isTrue);
      expect((await backup.readRecords()).hasSameRecords(incoming), isTrue);
      final recovered = TestRestoreJournal()..value = await journal.read();
      expect(await recovered.recover(() => backup, null), !removed);
      final after = await backup.readRecords();
      expect(after.hasSameRecords(removed ? incoming : before), isTrue);
      expect(await recovered.read(), isNull);
    });
  }

  for (final restart in [false, true]) {
    test('the rollback fits the same browser quota (restart=$restart)',
        () async {
      final accounts = FakeAccountRepository(restart ? incoming.accounts : []);
      final journal = TestRestoreJournal();
      final backup = BackupService(
        memoryRepository:
            _QuotaMemories(restart ? [] : before.memoryItems, accounts),
        accountRepository: accounts,
        shiftScheduleRepository: FakeShiftRepository([]),
        financeRepository:
            restart ? FakeFinanceRepository([]) : FailOnceFinanceRepository([]),
        journal: journal,
      );
      if (restart) {
        await journal.begin(before, null);
        expect(await journal.recover(() => backup, null), isTrue);
      } else {
        await expectLater(backup.restore(incoming), throwsStateError);
      }
      expect((await backup.readRecords()).hasSameRecords(before), isTrue);
      expect(await journal.read(), isNull);
    });
  }
}
