import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/app/app.dart';
import 'package:ezhednevnik_v2/src/features/finance/finance.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/state/memory_items_controller.dart';
import 'package:ezhednevnik_v2/src/features/security/state/security_provider.dart';
import 'package:ezhednevnik_v2/src/features/shift_schedules/state/shift_schedules_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../support/provider_test_support.dart';
import '../../support/widget_test_harness.dart';

const _finance = LocalFinanceRepository();
const _budgets = LocalFinanceBudgetRepository();

void main() {
  useTestEnvironment();

  for (final budget in [false, true]) {
    testWidgets(
        'отказ записи оставляет форму, повтор сохраняет один раз (лимит $budget)',
        (tester) async {
      final bank = _RefuseFirst();
      await _openFinance(tester, const Size(360, 800), overrides: [
        financeRepositoryProvider.overrideWithValue(bank),
        financeBudgetRepositoryProvider.overrideWithValue(bank),
      ]);
      await tester.tap(find
          .byKey(ValueKey(budget ? 'finance_budgets' : 'finance_add_expense')));
      await tester.pumpAndSettle();
      final amount = find.byKey(const ValueKey('finance_amount'));
      final name = find
          .byKey(ValueKey(budget ? 'finance_budget_name' : 'finance_category'));
      await tester.enterText(amount, '1300.25');
      await tester.enterText(name, 'Мадрид');
      if (!budget) {
        await tester.enterText(
            find.byKey(const ValueKey('finance_description')), 'Билеты #отдых');
      }
      await _save(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Ошибка сохранения'), findsOneWidget);
      expect(find.text('1300.25'), findsOneWidget);
      expect(find.text('Мадрид'), findsOneWidget);
      if (!budget) expect(find.text('Билеты #отдых'), findsOneWidget);
      expect(await bank.loadBudgets(), isEmpty);
      expect(await bank.loadAll(), isEmpty);
      await _save(tester);
      expect(amount, findsNothing);
      expect(bank.calls, 2);
      if (budget) {
        expect((await bank.loadBudgets()).single.amount, '1300.25');
      } else {
        expect((await bank.loadAll()).single.description, 'Билеты #отдых');
      }
    });
  }

  for (final budgets in [false, true]) {
    testWidgets(
        'отказ чтения не превращается в нулевые итоги, повтор доступен (лимиты $budgets)',
        (tester) async {
      final repo = _RefuseRead(budgets);
      await _openFinance(tester, const Size(360, 800), overrides: [
        financeRepositoryProvider.overrideWithValue(repo),
        financeBudgetRepositoryProvider.overrideWithValue(repo),
      ]);
      expect(tester.takeException(), isNull);
      expect(find.text('Не удалось загрузить данные'), findsOneWidget);
      if (!budgets) {
        expect(
            find.byKey(const ValueKey('finance_summary_card')), findsNothing);
      }
      repo.fail = false;
      await tester.tap(find.text('Повторить'));
      await tester.pumpAndSettle();
      expect(find.text('Не удалось загрузить данные'), findsNothing);
      expect(
          find.byKey(const ValueKey('finance_summary_card')), findsOneWidget);
      expect(find.byKey(const ValueKey('finance_budgets')), findsOneWidget);
    });
  }
  test('deleting a budget keeps its entries', () async {
    await _budgets.saveBudgets([_budget('trip', 'Поездка')]);
    await _finance.replaceAll([_expense('tickets', '1200', budgetId: 'trip')]);
    final container = testContainer();
    await container.read(financeBudgetsLoadProvider.future);
    await container.read(financeEntriesLoadProvider.future);
    expect(
      container.read(financeBudgetProgressProvider('trip'))?.spent.toString(),
      '1200',
    );

    await container
        .read(financeBudgetsControllerProvider.notifier)
        .delete('trip');

    expect(container.read(financeBudgetProgressProvider('trip')), isNull);
    expect(await _budgets.loadBudgets(), isEmpty);
    expect((await _finance.loadAll()).single.amount, '1200');
  });

  testWidgets('money is set aside, spent and counted', (tester) async {
    await _openFinance(tester, const Size(360, 800));

    // Лимитов ещё нет — клавиша сразу открывает новый.
    final budgets = find.byKey(const ValueKey('finance_budgets'));
    await tester.tap(budgets);
    await tester.pumpAndSettle();
    // Пустой лимит не сохраняется и говорит, чего не хватает.
    await _save(tester);
    expect(find.text('Напишите, на что эта сумма'), findsOneWidget);
    expect(find.text('Введите сумму больше нуля'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('finance_budget_name')),
      'Поездка в Сочи',
    );
    await tester.enterText(
      find.byKey(const ValueKey('finance_amount')),
      '30000',
    );
    await _save(tester);

    await tester.tap(budgets);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('finance_budget_add')), findsOneWidget);
    expect(find.text('30\u00A0000\u00A0₽'), findsOneWidget);
    expect(find.text('Осталось'), findsOneWidget);
    await tester.tap(find.text('Поездка в Сочи'));
    await tester.pumpAndSettle();
    expect(find.text('Трат пока нет'), findsOneWidget);

    // Расход с экрана лимита уже в нём, выбирать лимит второй раз не надо.
    await tester.tap(find.byKey(const ValueKey('finance_add_expense')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('finance_amount')),
      '12400',
    );
    await tester.enterText(
      find.byKey(const ValueKey('finance_category')),
      'Билеты',
    );
    await _save(tester);

    final remaining = tester
        .widget<Text>(find.byKey(const ValueKey('finance_budget_remaining')));
    expect(remaining.data, '17\u00A0600\u00A0₽');
    expect(find.byKey(const ValueKey('finance_budget_categories')),
        findsOneWidget);
    expect((await _finance.loadAll()).single.budgetId, isNotNull);
    expect(find.text('На что потрачено'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('finance_budget_menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('finance_budget_delete')));
    await tester.pumpAndSettle();
    await tester
        .tap(find.byKey(const ValueKey('finance_budget_delete_confirm')));
    await tester.pumpAndSettle();

    // Лимита нет, а расход остался в месяце.
    expect(budgets, findsOneWidget);
    expect(find.text('Поездка в Сочи'), findsNothing);
    expect(find.text('Билеты'), findsOneWidget);
    expect(await _budgets.loadBudgets(), isEmpty);
  });

  testWidgets('an entry opened by id keeps a budget this device has not got',
      (tester) async {
    await _finance.replaceAll([_expense('tickets', '100', budgetId: 'away')]);
    await _openById(tester, 'tickets');
    await tester.enterText(find.byKey(const ValueKey('finance_amount')), '200');
    await _save(tester, label: 'Save');

    final saved = (await _finance.loadAll()).single;
    expect(saved.amount, '200');
    expect(saved.budgetId, 'away');
  });

  testWidgets('unreadable budgets do not lock the entry', (tester) async {
    await _finance.replaceAll([_expense('tickets', '100', budgetId: 'trip')]);
    final budgets = _BrokenBudgets();
    await _openById(
      tester,
      'tickets',
      overrides: [financeBudgetRepositoryProvider.overrideWithValue(budgets)],
    );
    expect(find.byKey(const ValueKey('finance_budget')), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('finance_amount')), '200');
    await _save(tester, label: 'Save');

    final saved = (await _finance.loadAll()).single;
    expect(saved.amount, '200');
    expect(saved.budgetId, 'trip');
    expect(budgets.writes, 0);
  });

  testWidgets('an entry opened by id before finances shows its budget',
      (tester) async {
    await _budgets.saveBudgets([_budget('trip', 'Поездка')]);
    await _finance.replaceAll([_expense('tickets', '100', budgetId: 'trip')]);
    await _openById(tester, 'tickets');

    expect(find.text('Поездка'), findsOneWidget);
  });

  for (final width in [320.0, 360.0, 600.0, 840.0]) {
    testWidgets('the entry form fits ${width}px at 2.0x over the keyboard',
        (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.view.resetViewInsets);
      await _budgets.saveBudgets([
        _budget('trip', 'Очень длинное название большой семейной поездки'),
      ]);
      await _openFinance(tester, Size(width, 720));
      await tester.tap(find.byKey(const ValueKey('finance_add_expense')));
      await tester.pumpAndSettle();
      tester.view.viewInsets = FakeViewPadding(
        bottom: 300 * tester.view.devicePixelRatio,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      for (final key in ['finance_date', 'finance_budget']) {
        await tester.ensureVisible(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
      }
      final save = find.widgetWithText(FilledButton, 'Сохранить');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      expect(tester.getRect(save).bottom, lessThanOrEqualTo(420));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a month opens what its expenses went on', (tester) async {
    await _finance.replaceAll([
      _expense('one', '300'),
      _expense('two', '100').copyWith(category: 'Коммуналка'),
      _expense('three', '100').copyWith(category: 'Коммуналка'),
    ]);
    await _openFinance(tester, const Size(360, 800));
    final categories = find.byKey(const ValueKey('finance_month_categories'));
    final utilities = find.descendant(
      of: categories,
      matching: find.textContaining('Коммуналка'),
    );
    final toggle = find.byKey(const ValueKey('finance_categories_toggle'));
    // Подробности не отнимают места у записей, пока их не раскроют.
    expect(utilities, findsNothing);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(utilities, findsOneWidget);
    expect(
      find.descendant(of: categories, matching: find.text('200\u00A0₽')),
      findsOneWidget,
    );
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(utilities, findsNothing);
  });

  testWidgets('an entry added in a past month stays in that month',
      (tester) async {
    await _openFinance(tester, const Size(360, 800));
    await tester.tap(find.byKey(const ValueKey('finance_previous_month')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('finance_add_expense')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('finance_amount')), '50');
    await tester.enterText(
      find.byKey(const ValueKey('finance_category')),
      'Забытое',
    );
    await _save(tester);

    expect(find.text('Забытое'), findsOneWidget);
    final now = DateTime.now();
    expect(
      (await _finance.loadAll()).single.occurredOn,
      DateTime(now.year, now.month, 0),
    );
  });

  for (final width in [320.0, 360.0, 600.0, 840.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('budgets have no overflow at ${width}px and ${scale}x',
          (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        const name = 'Очень длинное название большой семейной поездки к морю';
        await _budgets.saveBudgets([
          _budget('trip', name),
          _budget('second', 'Ремонт'),
          _budget('third', 'Подарки'),
        ]);
        await _finance.replaceAll([
          _expense('over', '1234567890.12', budgetId: 'trip'),
          _expense('gift', '10', budgetId: 'third'),
        ]);
        await _openFinance(tester, Size(width, 900));
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const ValueKey('finance_budgets')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final row = find.byKey(const ValueKey('finance_budget_trip'));
        await tester.ensureVisible(row);
        await tester.pumpAndSettle();
        await tester.tap(row);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('finance_budget_overview')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}

/// Открывает операцию так, как её открывает поиск: финансов на экране ещё не
/// было, и ничего из них не прочитано.
Future<void> _openById(
  WidgetTester tester,
  String id, {
  List<Override> overrides = const [],
}) async {
  await tester.pumpWidget(
    testProviderScope(
      overrides: overrides,
      child: MaterialApp(
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => openFinanceEntryById(context, ref, id),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

class _BrokenBudgets implements FinanceBudgetRepository {
  var writes = 0;

  @override
  Future<List<FinanceBudget>> loadBudgets() async =>
      throw StateError('unreadable');

  @override
  Future<void> saveBudgets(List<FinanceBudget> budgets) async => writes++;
}

Future<void> _save(
  WidgetTester tester, {
  String label = 'Сохранить',
}) async {
  FocusManager.instance.primaryFocus?.unfocus();
  tester.testTextInput.hide();
  await tester.pumpAndSettle();
  final save = find.widgetWithText(FilledButton, label);
  await tester.ensureVisible(save);
  await tester.pumpAndSettle();
  await tester.tap(save);
  await tester.pumpAndSettle();
}

Future<void> _openFinance(WidgetTester tester, Size size,
    {List<Override> overrides = const []}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    testProviderScope(
      overrides: [
        ...overrides,
        securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
        memoryRepositoryProvider.overrideWithValue(EmptyMemoryRepository()),
        shiftScheduleRepositoryProvider.overrideWithValue(
          FakeShiftScheduleRepository(),
        ),
      ],
      child: const EzhednevnikV2App(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('top_finance')));
  await tester.pumpAndSettle();
}

FinanceBudget _budget(String id, String name) => FinanceBudget(
      id: id,
      name: name,
      amount: '30000',
      currencyCode: 'RUB',
      createdAt: DateTime(2026, 12, id.length),
      updatedAt: DateTime(2026, 12, id.length),
    );

FinanceEntry _expense(String id, String amount, {String? budgetId}) {
  final now = DateTime.now();
  return FinanceEntry(
    id: id,
    kind: FinanceEntryKind.expense,
    amount: amount,
    currencyCode: 'RUB',
    category: 'Очень длинная пользовательская категория',
    occurredOn: DateTime(now.year, now.month, now.day),
    createdAt: now,
    updatedAt: now,
    budgetId: budgetId,
  );
}

class _RefuseFirst extends LocalFinanceRepository
    implements FinanceBudgetRepository {
  int calls = 0;
  void check() {
    if (++calls == 1) throw StateError('write failed');
  }

  @override
  Future<void> upsertAll(List<FinanceEntry> entries) async {
    check();
    await super.upsertAll(entries);
  }

  @override
  Future<List<FinanceBudget>> loadBudgets() => _budgets.loadBudgets();
  @override
  Future<void> saveBudgets(List<FinanceBudget> rows) async {
    check();
    await _budgets.saveBudgets(rows);
  }
}

class _RefuseRead extends _RefuseFirst {
  _RefuseRead(this.budgets);
  final bool budgets;
  bool fail = true;
  @override
  Future<List<FinanceEntry>> loadAll() async {
    if (fail && !budgets) throw StateError('load failed');
    return super.loadAll();
  }

  @override
  Future<List<FinanceBudget>> loadBudgets() async {
    if (fail && budgets) throw StateError('load failed');
    return super.loadBudgets();
  }
}
