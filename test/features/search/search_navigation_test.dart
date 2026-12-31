import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/accounts/accounts.dart';
import 'package:ezhednevnik_v2/src/features/finance/finance.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/memory_items.dart';
import 'package:ezhednevnik_v2/src/features/shift_schedules/shift_schedules.dart';
import 'package:ezhednevnik_v2/src/features/shopping/shopping.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/widget_test_harness.dart';
import 'search_test_support.dart';

void main() {
  useTestEnvironment();
  testWidgets(
      'Находка другого раздела открывается по ID, и запрос ждёт возвращения',
      (tester) async {
    await openSearch(tester, SearchPage.finance, schedules: [
      ShiftSchedule(
        id: 'clinic',
        organizationName: 'Поликлиника',
        colorValue: 0xff2266aa,
        startDate: searchDate,
        workDays: 2,
        restDays: 2,
        updatedAt: searchDate,
      )
    ], records: [
      record('date', 'Датированная запись', undated: false),
      record('note', 'Записка из блокнота'),
      record('old', 'Сохранённое прошлое', status: MemoryStatus.archived),
    ]);
    final c = containerOf(tester);

    await c.read(shoppingListsControllerProvider.notifier).save(ShoppingList(
          id: 'cart',
          title: 'Список на выходные',
          items: [
            ShoppingItem(id: 'fruit', name: 'Мандарины', createdAt: searchDate)
          ],
          createdAt: searchDate,
          updatedAt: searchDate,
        ));

    await c.read(financeBudgetsControllerProvider.notifier).save(FinanceBudget(
          id: 'trip',
          name: 'Поездка в Карелию',
          amount: '12000',
          currencyCode: 'RUB',
          createdAt: searchDate,
          updatedAt: searchDate,
        ));

    await c.read(accountsControllerProvider.notifier).add(AccountItem(
          id: 'mail',
          serviceName: 'Почтовый сервис',
          login: 'частныйлогин',
          password: 'скрытыйпароль',
          note: '#закрыто',
          createdAt: searchDate,
          updatedAt: searchDate,
        ));

    await tester.pumpAndSettle();
    expect(keyed('tag_закрыто'), findsNothing);
    for (final secret in ['частныйлогин', 'скрытыйпароль', '#закрыто']) {
      await enterQuery(tester, secret);
      expect(keyed('result_accounts_mail'), findsNothing);
    }
    Future<void> verify<T extends Widget>(
        String query, String key, String? Function(T) id) async {
      await enterQuery(tester, query);
      final hit = keyed('result_$key');
      expect(hit, findsOneWidget, reason: query);
      await press(tester, hit);
      expect(id(tester.widget<T>(find.byType(T))), key.split('_').last);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(queryText(tester), query);
      expect(hit, findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await verify<ShoppingEditorScreen>(
        'мандарины', 'shopping_cart', (w) => w.listId);
    await verify<FinanceBudgetScreen>(
        'карелию', 'budgets_trip', (w) => w.budgetId);
    await verify<AccountEditorScreen>(
        'почтовый', 'accounts_mail', (w) => w.accountId);
    await verify<ShiftScheduleEditorScreen>(
        'поликлиника', 'shifts_clinic', (w) => w.scheduleId);
    await verify<MemoryItemDetailScreen>(
        'прошлое', 'archive_old', (w) => w.itemId);
    await verify<MemoryItemDetailScreen>(
        'блокнота', 'notes_note', (w) => w.itemId);
    await verify<MemoryItemDetailScreen>(
        'датированная', 'feed_date', (w) => w.itemId);
  });
}
