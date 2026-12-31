import 'dart:convert';

import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/sync_test_support.dart';

void main() {
  group('finance edits from 1.2.x', () {
    late SyncRemote remote;
    late AppCipher cipher;
    final created = DateTime.utc(2026, 8, 30, 10);
    final linked = _entry('shared', '10', created, budgetId: 'поездка');
    final edited = linked.copyWith(
      description: 'Новый комментарий',
      amount: '12.50',
      updatedAt: created.add(const Duration(minutes: 1)),
    );

    setUp(() {
      remote = SyncRemote();
      cipher = AppCipher.random();
      addTearDown(cipher.destroy);
    });

    Future<List<FinanceEntry>> run(List<FinanceEntry> items) async {
      await _run(remote, cipher, items, (result) => items = result);
      return items;
    }

    // 1.2.1 and 1.2.2 know nothing about budgets. Editing a finance
    // entry there replaces its whole payload with the older set of keys.
    Future<void> oldEdit(FinanceEntry item) async {
      final payload = item.toJson()..remove('budgetId');
      remote.seed(SyncRemoteEntity(
        kind: SyncEntityKind.financeEntry,
        entityId: item.id,
        encryptedPayload: await cipher.encryptString(jsonEncode(payload)),
        updatedAt: item.updatedAt,
      ));
    }

    test('keeps the link on a new device even before the author returns',
        () async {
      await run([linked]);
      await oldEdit(edited);

      final fresh = await run([]);
      expect(fresh.single.toJson(), edited.toJson());
      final author = await run([linked]);
      expect(author.single.toJson(), edited.toJson());
      final calls = remote.appliedBatches.length;
      await run(author);
      expect(remote.appliedBatches, hasLength(calls));
      expect(remote.storedEntities.values.map((r) => r.encryptedPayload),
          everyElement(isNot(contains('поездка'))));
    });

    test('upgrading a 1.2.x local copy with an equal clock restores its link',
        () async {
      await run([linked]);
      final stripped = _entry('shared', '10', created);
      final calls = remote.appliedBatches.length;
      final upgraded = await run([stripped]);
      expect(upgraded.single.toJson(), linked.toJson());
      expect(remote.appliedBatches, hasLength(calls));
      expect(identical(await run(upgraded), upgraded), isTrue);
    });

    test('an old SQLite edit loses fractions, not the link or creation time',
        () async {
      final original = linked.copyWith(
        createdAt: created.add(const Duration(microseconds: 893123)),
        updatedAt: created.add(const Duration(seconds: 4)),
      );
      await run([original]);
      // The 1.2.x SQLite row has whole seconds and a local time.
      await oldEdit(edited.copyWith(createdAt: created.toLocal()));
      final fresh = await run([]);
      expect(fresh.single.budgetId, original.budgetId);
      expect(fresh.single.createdAt, original.createdAt);
      expect(fresh.single.amount, edited.amount);
      expect((await run([original])).single.toJson(), fresh.single.toJson());
      expect(identical(await run(fresh), fresh), isTrue);
    });

    test('a reused ID with distinct creation time never inherits a link',
        () async {
      final a = created.add(const Duration(microseconds: 120100));
      final b = created.add(const Duration(microseconds: 120101));
      await run([linked.copyWith(createdAt: a, updatedAt: a)]);
      await oldEdit(edited.copyWith(createdAt: b));
      final fresh = await run([]);
      expect(fresh.single.budgetId, isNull);
      expect(fresh.single.createdAt, b);
      expect((await run([linked])).single.budgetId, isNull);
    });

    test('a stale linked copy respects an unlink at the same edit time',
        () async {
      await run([linked]);
      final detached = _entry('shared', '12', created).copyWith(
        updatedAt: edited.updatedAt,
      );
      await run([detached]);
      final stale = await run([edited]);
      expect(stale.single.toJson(), detached.toJson());
      expect(identical(await run(stale), stale), isTrue);
    });

    test('deleting a linked expense retires both rows and never revives it',
        () async {
      await run([linked]);
      final deleted = MemoryTombstoneStore();
      await deleted.markDeleted('user', linked.id, edited.updatedAt,
          kind: SyncEntityKind.financeEntry);
      await _run(remote, cipher, [], (_) {}, tombstones: deleted);
      expect(remote.appliedBatches, [2, 2]);
      expect(remote.storedEntities.values.every((e) => e.isDeleted), isTrue);
      expect(await run([linked]), isEmpty);
      expect(await run([]), isEmpty);
      expect(remote.appliedBatches, [2, 2]);
    });

    test('a deliberate unlink survives a subsequent old edit', () async {
      await run([linked]);
      final detached = _entry('shared', '10', created).copyWith(
        updatedAt: created.add(const Duration(seconds: 20)),
      );
      await run([detached]);
      expect((await run([linked])).single.budgetId, isNull);
      await oldEdit(edited);
      expect((await run([linked])).single.budgetId, isNull);
      expect((await run([])).single.budgetId, isNull);
    });

    test('keeps the latest reassignment, including on a stale device',
        () async {
      await run([linked]);
      final moved = _entry('shared', '10', created, budgetId: 'home')
          .copyWith(updatedAt: created.add(const Duration(seconds: 10)));
      await run([moved]);
      await oldEdit(edited);
      final actual = (await run([linked])).single;
      expect(actual.budgetId, 'home');
      expect(actual.description, edited.description);
      expect(actual.amount, '12.5');
      expect(actual.updatedAt, edited.updatedAt);
    });

    test('a network failure cannot publish an entry without its link',
        () async {
      final interrupted = _FailingUpload(1);
      await expectLater(
        _run(interrupted, cipher, [linked], (_) {}),
        throwsStateError,
      );
      expect(interrupted.storedEntities, isEmpty);
      await _run(interrupted, cipher, [linked], (_) {});
      expect(interrupted.appliedBatches, [2]);
    });

    test('a rejected detach retains both previous halves until retry',
        () async {
      final interrupted = _FailingUpload(2);
      await _run(interrupted, cipher, [linked], (_) {});
      final detached =
          _entry('shared', '12', created).copyWith(updatedAt: edited.updatedAt);
      await expectLater(
        _run(interrupted, cipher, [detached], (_) {}),
        throwsStateError,
      );
      var before = <FinanceEntry>[];
      await _run(interrupted, cipher, before, (items) => before = items);
      expect(before.single.toJson(), linked.toJson());
      await _run(interrupted, cipher, [detached], (_) {});
      await _run(interrupted, cipher, before, (items) => before = items);
      expect(before.single.toJson(), detached.toJson());
      expect(interrupted.appliedBatches, [2, 2]);
    });

    test('a full batch ends on a pair and a retry sends only missing pairs',
        () async {
      final interrupted = _FailingUpload(2);
      final items = [
        for (var index = 0; index < 101; index++)
          _entry('op-$index', '10', created, budgetId: 'trip'),
      ];
      await expectLater(
          _run(interrupted, cipher, items, (_) {}), throwsStateError);
      expect(interrupted.storedEntities, hasLength(200));
      expect(
          interrupted.storedEntities.values
              .where((r) => r.kind == SyncEntityKind.financeEntry),
          hasLength(100));
      await _run(interrupted, cipher, items, (_) {});
      expect(interrupted.appliedBatches, [200, 2]);
    });

    test('link keys fit the cloud limit even for a 200 character id', () async {
      final longId = 'x' * 200;
      final item = _entry(longId, '10', created, budgetId: 'trip');
      await run([item]);
      for (final row in remote.storedEntities.values) {
        expect(row.entityId.length, lessThanOrEqualTo(200));
      }
      await oldEdit(item.copyWith(updatedAt: edited.updatedAt));
      expect((await run([])).single.budgetId, 'trip');
    });
  });

  test('finance edits use latest updatedAt and remain encrypted', () async {
    final remote = SyncRemote();
    final key = List<int>.generate(32, (index) => index + 1);
    final firstCipher = AppCipher.fromKeyBytes(key);
    final secondCipher = AppCipher.fromKeyBytes(key);
    addTearDown(firstCipher.destroy);
    addTearDown(secondCipher.destroy);
    final created = DateTime.utc(2026, 8, 30, 10);
    var first = [_entry('shared', '10', created)];
    var second = <FinanceEntry>[];

    await _run(remote, firstCipher, first, (value) => first = value);
    await _run(remote, secondCipher, second, (value) => second = value);
    second = [
      second.single.copyWith(
        amount: '12.50',
        updatedAt: created.add(const Duration(minutes: 1)),
      ),
    ];
    await _run(remote, secondCipher, second, (value) => second = value);
    await _run(remote, firstCipher, first, (value) => first = value);

    expect(first.single.amount, '12.5');
    final stored = remote.storedEntities['finance_entry:shared']!;
    expect(stored.kind, SyncEntityKind.financeEntry);
    expect(stored.encryptedPayload, isNot(contains('12.5')));
  });

  test('finance tombstone removes a stale entry on another device', () async {
    final remote = SyncRemote();
    final key = List<int>.generate(32, (index) => index + 11);
    final firstCipher = AppCipher.fromKeyBytes(key);
    final secondCipher = AppCipher.fromKeyBytes(key);
    final firstTombstones = MemoryTombstoneStore();
    final secondTombstones = MemoryTombstoneStore();
    addTearDown(firstCipher.destroy);
    addTearDown(secondCipher.destroy);
    final created = DateTime.utc(2026, 8, 30, 10);
    var first = [_entry('deleted', '25', created)];
    var second = <FinanceEntry>[];

    await _run(
      remote,
      firstCipher,
      first,
      (value) => first = value,
      tombstones: firstTombstones,
    );
    await _run(
      remote,
      secondCipher,
      second,
      (value) => second = value,
      tombstones: secondTombstones,
    );
    first = [];
    await firstTombstones.markDeleted(
      'user',
      'deleted',
      created.add(const Duration(minutes: 1)),
      kind: SyncEntityKind.financeEntry,
    );
    await _run(
      remote,
      firstCipher,
      first,
      (value) => first = value,
      tombstones: firstTombstones,
    );
    await _run(
      remote,
      secondCipher,
      second,
      (value) => second = value,
      tombstones: secondTombstones,
    );

    expect(second, isEmpty);
    expect(remote.storedEntities['finance_entry:deleted']!.isDeleted, isTrue);
  });
}

class _FailingUpload extends SyncRemote {
  _FailingUpload(this.failAt);
  final int failAt;
  int calls = 0;

  @override
  Future<void> applyEntities(List<SyncRemoteEntity> entities) async {
    if (++calls == failAt) throw StateError('connection dropped');
    await super.applyEntities(entities);
  }
}

Future<void> _run(
  SyncRemote remote,
  AppCipher cipher,
  List<FinanceEntry> entries,
  void Function(List<FinanceEntry>) replace, {
  MemoryTombstoneStore? tombstones,
}) {
  return sync(
    remote: remote,
    cipher: cipher,
    tombstones: tombstones ?? MemoryTombstoneStore(),
    financeEntries: entries,
    replaceFinanceEntries: (value) async => replace(value),
    shifts: const [],
    replaceShifts: (_) async {},
    accounts: const [],
    replaceAccounts: (_) async {},
  ).then((_) {});
}

FinanceEntry _entry(String id, String amount, DateTime date,
        {String? budgetId}) =>
    FinanceEntry(
      id: id,
      budgetId: budgetId,
      kind: FinanceEntryKind.expense,
      amount: amount,
      currencyCode: 'RUB',
      category: 'Продукты',
      occurredOn: date,
      createdAt: date,
      updatedAt: date,
    );
