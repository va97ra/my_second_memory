import 'dart:async';

import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/finance/finance.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/provider_test_support.dart';
import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();
  late _Entries store;
  late FinanceController finance;
  final date = DateTime(2026, 10, 3);
  FinanceEntry row(String id, String amount) => FinanceEntry(
        id: id,
        kind: FinanceEntryKind.expense,
        amount: amount,
        currencyCode: 'RUB',
        category: 'Train',
        occurredOn: date,
        createdAt: date,
        updatedAt: date,
        budgetId: 'trip',
      );
  setUp(() async {
    store = _Entries();
    await store.replaceAll([row('one', '15')]);
    final container = testContainer(
        overrides: [financeRepositoryProvider.overrideWithValue(store)]);
    finance = container.read(financeControllerProvider.notifier);
    await finance.load();
  });

  test(
      'при отказе добавления, изменения или удаления суммы остаются как на диске',
      () async {
    await expectLater(finance.add(row('two', '40')), throwsStateError);
    expect(finance.state.single.id, 'one');
    await expectLater(finance.update(row('one', '600')), throwsStateError);
    expect(finance.state.single.amount, '15');
    await expectLater(finance.delete('one'), throwsStateError);
    expect(finance.state.single.amount, '15');
    expect((await store.loadAll()).single.amount, '15');
  });

  test(
      'сбой второй части синхронизации перечитывает фактически записанные строки',
      () async {
    store.failUpserts = false;
    await expectLater(finance.replaceAll([row('two', '40')]), throwsStateError);
    final saved = await store.loadAll();
    expect(saved.map((v) => v.id), unorderedEquals(['one', 'two']));
    expect(finance.state.map((v) => v.toJson()),
        unorderedEquals(saved.map((v) => v.toJson())));
    store.failDeletes = false;
    await finance.replaceAll([row('two', '40')]);
    expect((await store.loadAll()).single.id, 'two');
  });

  test(
      'сумму видно только после записи, повторный запрос с тем же ID не удваивает расход',
      () async {
    store.block = Completer<void>();
    store.failUpserts = false;
    final value = row('two', '40');
    final writing = finance.add(value);
    await store.started.future;
    final ids = finance.state.map((e) => e.id).toList();
    store.block!.complete();
    await writing;
    await finance.add(value);
    expect(ids, ['one']);
    expect(finance.state, hasLength(2));
    expect(await store.loadAll(), hasLength(2));
  });

  test('повторная правка удалённой операции не воскрешает её', () async {
    store.failDeletes = false;
    store.failUpserts = false;
    await finance.delete('one');
    await expectLater(finance.update(row('one', '25')), throwsStateError);
    expect(await store.loadAll(), isEmpty);
    expect(finance.state, isEmpty);
  });
}

class _Entries extends LocalFinanceRepository {
  var failUpserts = true, failDeletes = true;
  final started = Completer<void>();
  Completer<void>? block;
  @override
  Future<void> upsertAll(List<FinanceEntry> rows) async {
    if (rows.isEmpty) return;
    if (!started.isCompleted) started.complete();
    if (block != null) await block!.future;
    if (failUpserts) throw StateError('no space');
    await super.upsertAll(rows);
  }

  @override
  Future<void> deleteAll(List<String> ids) async {
    if (ids.isEmpty) return;
    if (failDeletes) throw StateError('no space');
    await super.deleteAll(ids);
  }
}
