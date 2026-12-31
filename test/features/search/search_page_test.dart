import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/backup_test_support.dart';
import '../../support/widget_test_harness.dart';
import 'search_test_support.dart';

void main() {
  useTestEnvironment();

  testWidgets('Лупа ищет на своей странице и чужого рядом не показывает',
      (tester) async {
    await openSearch(tester, SearchPage.notes,
        records: [
          record('note', 'Замена счётчика #дом'),
          record('dated', 'Счётчик на даче #дача', undated: false),
        ],
        finance: FakeFinanceRepository(
            [transaction('pay', '100', description: 'Новый счётчик')]));
    // Теги тоже только свои.
    expect(keyed('tag_дом'), findsOneWidget);
    expect(keyed('tag_дача'), findsNothing);
    expect(keyed('tag_коммуналка'), findsNothing);

    await enterQuery(tester, 'счетчик');
    expect(find.textContaining('Замена счётчика'), findsOneWidget);
    expect(find.text('Есть в других местах'), findsNothing);
    expect(keyed('result_feed_dated'), findsNothing);
    expect(keyed('result_finance_pay'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Слова нет на странице — видно, где оно есть, и оттуда можно '
      'вернуться к запросу', (tester) async {
    await openSearch(tester, SearchPage.feed,
        records: [record('today', 'Покраска забора', undated: false)],
        finance: FakeFinanceRepository([
          transaction('meter', '122.55',
              description: 'Поверка счётчика на Ленина', month: 3)
        ]));
    await enterQuery(tester, 'ленина счетчик');
    expect(find.text('Записи не найдены'), findsOneWidget);
    expect(find.text('Есть в других местах'), findsOneWidget);
    final result = keyed('result_finance_meter');
    await press(tester, result);
    expect(keyed('finance_amount'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(queryText(tester), 'ленина счетчик');
    expect(result, findsOneWidget);

    await enterQuery(tester, 'гагарина');
    expect(find.text('Есть в других местах'), findsNothing);
    expect(
        find.text('Попробуйте другое слово или часть слова'), findsOneWidget);
    await press(tester, keyed('feed_search_clear'));
    expect(find.text('Записи не найдены'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Подсказка дополняет последнее слово. Похожий тег не находится',
      (tester) async {
    await openSearch(tester, SearchPage.notes, records: [
      record('a', 'Дом один #счёт'),
      record('b', 'Дом два #счётчик'),
      record('c', 'Свет три #счёт')
    ]);
    await enterQuery(tester, 'дом #сч');
    await press(tester, keyed('tag_счет'));
    expect(queryText(tester), 'дом #счёт');
    expect(find.textContaining('Дом один'), findsOneWidget);
    expect(find.textContaining('Дом два'), findsNothing);
    expect(find.textContaining('Свет три'), findsNothing);
    await press(tester, keyed('feed_search_clear'));
    expect(keyed('tag_счетчик'), findsOneWidget);
  });

  testWidgets('Tab доводит до тега, Enter открывает его записи без мыши',
      (tester) async {
    await openSearch(tester, SearchPage.notes, records: [
      record('n', 'Записка про море #лето'),
      record('m', 'Другая')
    ]);
    bool focused() =>
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<KeycapChip>()
            ?.key ==
        const ValueKey('tag_лето');
    for (var n = 0; n < 16 && !focused(); n++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
    }
    expect(focused(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.textContaining('Записка про море'), findsOneWidget);
    expect(find.text('Другая'), findsNothing);
  });

  testWidgets('Раздел не прочитался — поиск говорит об этом и читает его снова',
      (tester) async {
    final repo = _RetryFinance([transaction('a', '10')]);
    await openSearch(tester, SearchPage.notes, finance: repo);
    await enterQuery(tester, 'платёж');
    expect(find.textContaining('Недоступно · Финансы'), findsOneWidget);
    repo.offline = false;
    await press(tester, keyed('search_retry'));
    expect(keyed('search_retry'), findsNothing);
    expect(keyed('result_finance_a'), findsOneWidget);
  });

  for (final page in SearchPage.values) {
    for (final width in [320.0, 360.0, 840.0]) {
      testWidgets('Лупа ($page) при $width, клавиатуре и крупном тексте',
          (tester) async {
        const tag = 'ежемесячные_платежи_за_электроэнергию_и_водоснабжение';
        await openSearch(tester, page,
            size: Size(width, 700),
            records: [
              record('note', 'Срок оплаты #$tag'),
              record('dated', 'Срок оплаты #$tag', undated: false),
            ],
            finance: FakeFinanceRepository([
              transaction('fees', '999999999.99',
                  category:
                      'Расчёты за коммунальные услуги и общедомовые нужды',
                  description: 'Счёт #$tag'),
            ]));
        for (final scale in [1.0, 1.3, 2.0]) {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          tester.view.viewInsets = const FakeViewPadding(bottom: 300);
          await tester.pumpAndSettle();
          expect(keyed('tag_$tag'), findsOneWidget);
          for (final query in ['#$tag', 'нет такого слова']) {
            await enterQuery(tester, query);
            expect(tester.takeException(), isNull, reason: '$scale $query');
          }
          tester.view.resetViewInsets();
          await enterQuery(tester, '');
          expect(tester.takeException(), isNull);
        }
      });
    }
  }
}

class _RetryFinance extends FakeFinanceRepository {
  _RetryFinance(super.entries);
  bool offline = true;
  @override
  Future<List<FinanceEntry>> loadAll() async {
    if (offline) throw StateError('Offline');
    return super.loadAll();
  }
}
