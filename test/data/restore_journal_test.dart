import 'dart:io';

import 'package:drift/native.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_data/ez_data_io.dart';
import 'package:ezhednevnik_v2/src/app/local_storage_scope_provider.dart';
import 'package:ezhednevnik_v2/src/features/backup/backup.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/backup_test_support.dart';
import '../support/local_storage_test_support.dart';
import '../support/test_restore_journal.dart';
import '../support/widget_test_harness.dart';

class _Native extends TestLocalStorage {
  _Native(this.root)
      : super(AppDatabase(NativeDatabase(File('${root.path}/app.sqlite'))));
  final Directory root;
  @override
  RestoreJournal get restoreJournal => FileRestoreJournal(directory: root);
}

class _Browser extends TestLocalStorageScope {
  @override
  RestoreJournal get restoreJournal => const PreferencesRestoreJournal();
}

class _Unavailable extends TestRestoreJournal {
  @override
  Future<void> create(String value) async => throw StateError('Storage full');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final date = DateTime(2026, 12, 30, 17, 15, 35, 30, 650);
  BackupRestoreData diary(String id) => BackupRestoreData(
        memoryItems: [memoryItem(id, date)],
        shiftSchedules: [shiftSchedule(id, date)],
        accounts: [account(id, date)],
        financeEntries: [financeEntry(id, date)],
      );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('cold startup recovers interrupted SQLite and preferences together',
      () async {
    final root = await Directory.systemTemp.createTemp('restore_test_');
    addTearDown(() => root.delete(recursive: true));
    Future<ProviderContainer> start(_Native db) async {
      final app = ProviderContainer(overrides: [
        localStorageScopeProvider.overrideWithValue(db),
        securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
      ]);
      await app.read(securitySessionProvider.notifier).load();
      return app;
    }

    final before = diary('before');
    final incoming = diary('incoming');
    final first = _Native(root);
    final firstApp = await start(first);
    final backup = firstApp.read(backupServiceProvider);
    await backup.restore(before);
    expect(await first.restoreJournal.read(), isNull);
    await first.restoreJournal.begin(await backup.readRecords(), null);
    await backup.memoryRepository.replaceAll(incoming.memoryItems);
    await backup.accountRepository.saveAccounts(incoming.accounts);
    firstApp.dispose();
    await first.close();

    final second = _Native(root);
    addTearDown(second.close);
    final secondApp = await start(second);
    addTearDown(secondApp.dispose);
    final after = await secondApp.read(backupServiceProvider).readRecords();
    expect(after.hasSameRecords(before), isTrue);
    expect(await second.restoreJournal.read(), isNull);
    expect(secondApp.read(securitySessionProvider).canReadData, isTrue);
  });

  test('a protected web journal stays private and waits for the right PIN',
      () async {
    final store = _Browser();
    final service = SecurityService();
    final app = ProviderContainer(overrides: [
      localStorageScopeProvider.overrideWithValue(store),
      securityServiceProvider.overrideWithValue(service),
    ]);
    addTearDown(app.dispose);
    final session = app.read(securitySessionProvider.notifier);
    await session.load();
    await session.setPin('1852');
    final original = diary('private-item');
    final backup = app.read(backupServiceProvider);
    await backup.restore(original);
    await store.restoreJournal.begin(original, session.state.cipher);
    final saved = await store.restoreJournal.read();
    expect(saved, isNotNull);
    expect(saved, isNot(contains('private-item')));
    expect(saved, isNot(contains('memoryItems')));
    await backup.memoryRepository.replaceAll(diary('changed').memoryItems);
    session.lock();
    await session.load();
    expect(await session.unlockWithPin('1853'), isFalse);
    expect(session.state.canReadData, isFalse);
    expect(await store.restoreJournal.read(), saved);
    expect(await session.unlockWithPin('1852'), isTrue);
    final after = await app.read(backupServiceProvider).readRecords();
    expect(after.hasSameRecords(original), isTrue);
    expect(await store.restoreJournal.read(), isNull);
    expect(await store.memoryRepository.loadAll(), isEmpty);
  });

  test('no space for a journal refuses to replace any records', () async {
    final before = diary('unchanged');
    final service = BackupService(
      memoryRepository: FakeMemoryRepository(before.memoryItems),
      shiftScheduleRepository: FakeShiftRepository(before.shiftSchedules),
      financeRepository: FakeFinanceRepository(before.financeEntries),
      accountRepository: FakeAccountRepository(before.accounts),
      journal: _Unavailable(),
    );
    await expectLater(service.restore(diary('new')), throwsStateError);
    expect((await service.readRecords()).hasSameRecords(before), isTrue);
  });

  testWidgets('a broken journal blocks the diary and allows an explicit retry',
      (tester) async {
    final store = TestLocalStorageScope();
    final journal = store.restoreJournal;
    await journal.begin(diary('before'), null);
    final valid = (await journal.read())!;
    await journal.remove();
    await journal.create(valid.replaceFirst('before', 'changed'));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
        localStorageScopeProvider.overrideWithValue(store),
      ],
      child: const MaterialApp(
        home: SecurityGate(child: Text('open diary')),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('open diary'), findsNothing);
    expect(await store.memoryRepository.loadAll(), isEmpty);
    expect(await journal.read(), isNotNull);
    expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
    await journal.remove();
    await journal.create(valid);
    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.pumpAndSettle();
    expect(find.text('open diary'), findsOneWidget);
    expect((await store.memoryRepository.loadAll()).single.id, 'before');
    expect(await journal.read(), isNull);
  });
}
