import 'package:ezhednevnik_v2/src/features/finance/finance.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/backup_test_support.dart';
import '../../support/widget_test_harness.dart';
import 'search_test_support.dart';

void main() {
  useTestEnvironment();

  Finder month(int month, String currency) =>
      find.byKey(ValueKey((DateTime(2026, month), currency)));
  Finder total(Finder month, String text) => find.descendant(
        of: find.descendant(
            of: month, matching: find.byType(FinanceSummaryCard)),
        matching: find.text(text),
      );

  testWidgets('Комментарий прошлых месяцев находится и правится из находок',
      (tester) async {
    final repo = FakeFinanceRepository([
      transaction('meter', '122.55',
          description: 'Поверка счётчика на Ленина', currency: 'EUR', month: 3),
      transaction('water', '250'),
    ]);
    await openSearch(tester, SearchPage.finance, finance: repo);
    // Слово ещё не набрано: под строкой открытый месяц.
    expect(keyed('finance_scroll'), findsOneWidget);

    await enterQuery(tester, 'ленина счетчик');
    expect(month(3, 'EUR'), findsOneWidget);
    expect(keyed('finance_entry_meter'), findsOneWidget);
    expect(keyed('finance_entry_water'), findsNothing);
    // Дописывать в выписку нечего.
    expect(keyed('finance_add_expense'), findsNothing);

    await press(tester, keyed('finance_entry_meter'));
    await tester.enterText(keyed('finance_description'), 'Поверка, Ленина 5');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await press(tester, find.widgetWithText(FilledButton, 'Сохранить'));
    expect(repo.entries.first.description, 'Поверка, Ленина 5');

    // Слова «счётчик» в операции больше нет.
    expect(queryText(tester), 'ленина счетчик');
    expect(keyed('finance_entry_meter'), findsNothing);
    expect(find.text('Записи не найдены'), findsOneWidget);
    await enterQuery(tester, 'поверка');
    expect(keyed('finance_entry_meter'), findsOneWidget);

    await tester.tap(keyed('finance_search'));
    await tester.pumpAndSettle();
    expect(keyed('feed_search_field'), findsNothing);
    expect(keyed('finance_next_month'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'По тегу виден итог каждого месяца: доход, расход, категории, валюты',
      (tester) async {
    await openSearch(tester, SearchPage.finance,
        size: const Size(600, 1900),
        finance: FakeFinanceRepository([
          transaction('heat', '400.5', category: 'Отопление'),
          transaction('water', '250',
              category: 'Вода', description: '#КОММУНАЛКА #коммуналка'),
          transaction('return', '60', income: true),
          transaction('other', '70000', description: '#коммуналкаплюс'),
          transaction('nov', '111', month: 11),
          transaction('europe', '39', currency: 'EUR'),
        ]));
    final tag = keyed('tag_коммуналка');
    expect(find.descendant(of: tag, matching: find.textContaining('5')),
        findsOneWidget);
    await press(tester, tag);
    expect(queryText(tester).toLowerCase(), '#коммуналка');

    final rub = month(12, 'RUB');
    for (final value in ['+60', '−650,50', '−590,50']) {
      expect(total(rub, '$value\u00a0₽'), findsOneWidget, reason: value);
    }
    final totals =
        find.descendant(of: rub, matching: keyed('finance_month_categories'));
    await press(
        tester,
        find.descendant(
            of: totals, matching: keyed('finance_categories_toggle')));
    for (final (category, shown) in [
      ('Отопление', findsOneWidget),
      ('Вода', findsOneWidget),
      ('Квартира', findsNothing),
    ]) {
      expect(
          find.descendant(of: totals, matching: find.textContaining(category)),
          shown,
          reason: category);
    }
    expect(total(month(12, 'EUR'), '−39\u00a0€'), findsWidgets);
    expect(total(month(11, 'RUB'), '−111\u00a0₽'), findsWidgets);
    // Похожий тег в итог не входит.
    expect(keyed('finance_entry_other'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
