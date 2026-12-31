import 'dart:async';

import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/app/local_diary_operations.dart';
import 'package:ezhednevnik_v2/src/features/accounts/state/accounts_controller.dart';
import 'package:ezhednevnik_v2/src/features/shift_schedules/state/shift_schedules_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../support/provider_test_support.dart';

void main() {
  test('создание копии дожидается записи, принятой до открытия диалога',
      () async {
    final repository = _Accounts();
    final container = testContainer(overrides: [
      accountRepositoryProvider.overrideWithValue(repository),
    ]);
    final accounts = container.read(accountsControllerProvider.notifier);
    final date = DateTime(2026);
    final writing = accounts.add(AccountItem(
      id: 'last',
      serviceName: 'last',
      login: '',
      password: '',
      createdAt: date,
      updatedAt: date,
    ));
    await repository.started.future;
    final snapshot = container
        .read(localDiaryOperationsProvider.notifier)
        .exclusive(repository.loadAccounts);
    await Future<void>.delayed(Duration.zero);
    repository.release.complete();
    await writing;
    expect((await snapshot).map((a) => a.id), ['last']);
  });

  test('очередь старого сеанса не сохраняет данные в другом хранилище',
      () async {
    final old = _Accounts();
    final current = _Accounts()..started.complete();
    final source = testValueProvider<AccountRepository>(old);
    final container = testContainer(overrides: [
      accountRepositoryProvider.overrideWith((ref) => ref.watch(source)),
    ]);
    final controller = container.read(accountsControllerProvider.notifier);
    final date = DateTime(2026);
    AccountItem entry(String id) => AccountItem(
        id: id,
        serviceName: id,
        login: '',
        password: '',
        createdAt: date,
        updatedAt: date);
    final first = controller.add(entry('first'));
    await old.started.future;
    final second =
        expectLater(controller.add(entry('second')), throwsStateError);
    await Future<void>.delayed(Duration.zero);
    container.read(source.notifier).set(current);
    await container.read(accountsControllerProvider.notifier).load();
    old.release.complete();
    await first;
    await second;
    expect(current.saved, isEmpty);
  });

  test('an older account save cannot overwrite a concurrent sync merge',
      () async {
    final repository = _Accounts();
    final controller = testContainer(overrides: [
      accountRepositoryProvider.overrideWithValue(repository)
    ]).read(accountsControllerProvider.notifier);
    await controller.load();
    final now = DateTime(2026);
    AccountItem account(String id) => AccountItem(
        id: id,
        serviceName: id,
        login: '',
        password: '',
        createdAt: now,
        updatedAt: now);
    final first = controller.add(account('local'));
    await repository.started.future;
    final second =
        controller.replaceAllFromSync([account('cloud')], baseline: []);
    await Future<void>.delayed(Duration.zero);
    repository.release.complete();
    await Future.wait([first, second]);
    expect(
        repository.saved.map((a) => a.id), unorderedEquals(['local', 'cloud']));
  });

  test('an older shift save cannot overwrite a concurrent sync merge',
      () async {
    final repository = _Shifts();
    final controller = testContainer(overrides: [
      shiftScheduleRepositoryProvider.overrideWithValue(repository)
    ]).read(shiftSchedulesControllerProvider.notifier);
    await controller.load();
    ShiftSchedule shift(String id) => ShiftSchedule(
        id: id,
        organizationName: id,
        colorValue: 0xFF1976D2,
        startDate: DateTime(2026),
        workDays: 1,
        restDays: 3,
        updatedAt: DateTime(2026));
    final first = controller.add(shift('local'));
    await repository.started.future;
    final second =
        controller.replaceAllFromSync([shift('cloud')], baseline: []);
    await Future<void>.delayed(Duration.zero);
    repository.release.complete();
    await Future.wait([first, second]);
    expect(
        repository.saved.map((s) => s.id), unorderedEquals(['local', 'cloud']));
  });
}

class _DelayedStore<T> {
  final started = Completer<void>();
  final release = Completer<void>();
  List<T> saved = [];
  Future<void> save(List<T> items) async {
    if (!started.isCompleted) {
      started.complete();
      await release.future;
    }
    saved = items;
  }
}

class _Accounts extends _DelayedStore<AccountItem>
    implements AccountRepository {
  @override
  Future<List<AccountItem>> loadAccounts() async => saved;
  @override
  Future<void> saveAccounts(List<AccountItem> accounts) => save(accounts);
}

class _Shifts extends _DelayedStore<ShiftSchedule>
    implements ShiftScheduleRepository {
  @override
  Future<List<ShiftSchedule>> loadSchedules() async => saved;
  @override
  Future<void> saveSchedules(List<ShiftSchedule> schedules) => save(schedules);
}
