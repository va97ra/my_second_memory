import 'dart:io';

import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/finance/state/finance_controller.dart';
import 'package:ezhednevnik_v2/src/features/finance/state/finance_receipt_capture.dart';
import 'package:ezhednevnik_v2/src/features/finance/ui/finance_screen.dart';
import 'package:ezhednevnik_v2/src/features/shopping/state/shopping_lists_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/provider_test_support.dart' show testContainer;
import '../../support/widget_test_harness.dart';

const _receipt =
    't=20261127T1423&s=611.50&fn=9999000000000001&i=12345&fp=1234567890&n=1';

void main() {
  useTestEnvironment();

  test('reads a purchase date and exact amount and rejects other codes', () {
    final receipt = FinanceReceipt.tryParse(_receipt)!;
    expect(receipt.amount, '611.5');
    expect(receipt.occurredOn, DateTime(2026, 11, 27));
    expect(
        FinanceReceipt.tryParse(_receipt.replaceFirst('n=1', 'n=2')), isNull);
    expect(
        FinanceReceipt.tryParse(_receipt.replaceFirst('20261127', '20261131')),
        isNull);
    expect(FinanceReceipt.tryParse('$_receipt&s=3.00'), isNull);
    expect(FinanceReceipt.tryParse('https://example.test/?$_receipt'), isNull);
  });

  test(
      'concurrent reads of one receipt save one expense and preserve later edits',
      () async {
    const repository = LocalFinanceRepository();
    final container = testContainer(
        overrides: [financeRepositoryProvider.overrideWithValue(repository)]);
    final controller = container.read(financeControllerProvider.notifier);
    final receipt = FinanceReceipt.tryParse(_receipt)!;
    final results = await Future.wait([
      controller.importReceipt(receipt, category: 'Кассовый чек'),
      controller.importReceipt(receipt, category: 'Кассовый чек'),
    ]);
    expect(results.where((result) => result.added), hasLength(1));
    final stored = (await repository.loadAll()).single;
    await controller.update(stored.copyWith(category: 'Продукты'));
    final reopened = testContainer(overrides: [
      financeRepositoryProvider.overrideWithValue(repository),
    ]).read(financeControllerProvider.notifier);
    final duplicate =
        await reopened.importReceipt(receipt, category: 'Кассовый чек');
    expect(duplicate.added, isFalse);
    expect((await repository.loadAll()).single.category, 'Продукты');
  });

  testWidgets('reads a receipt image and adds its expense in the ruble journal',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final receipt = await tester.runAsync(() async => decodeFinanceReceiptPhoto(
          await File('test/fixtures/finance_receipt_qr.png').readAsBytes(),
        ));
    expect(receipt?.amount, '611.5');
    const repository = LocalFinanceRepository();
    await (await SharedPreferences.getInstance())
        .setString('finance_selected_currency_v1', 'USD');
    await tester.pumpWidget(testProviderScope(
        overrides: [
          financeRepositoryProvider.overrideWithValue(repository),
          financeReceiptCaptureProvider.overrideWithValue(() async => receipt),
        ],
        child: MaterialApp(
          locale: const Locale('ru'),
          supportedLocales: const [Locale('ru'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const Scaffold(body: FinanceScreen()),
        )));
    await tester.pumpAndSettle();
    final scan = find.byKey(const ValueKey('finance_scan_receipt'));
    await tester.tap(scan);
    await tester.pumpAndSettle();
    final expense = (await repository.loadAll()).single;
    expect(expense.kind, FinanceEntryKind.expense);
    expect(expense.currencyCode, 'RUB');
    expect(expense.occurredOn, DateTime(2026, 11, 27));
    expect(find.byKey(ValueKey('finance_entry_${expense.id}')), findsOneWidget);
    expect(find.text('Добавлен расход 611,50\u00A0₽'), findsOneWidget);

    await tester.tap(scan);
    await tester.pumpAndSettle();
    expect(await repository.loadAll(), hasLength(1));
    expect(
        find.text('Этот чек уже в расходах (611,50\u00A0₽)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'a receipt already attached to a shopping trip is not added again',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final receipt = FinanceReceipt.tryParse(_receipt)!;
    const repository = LocalFinanceRepository();
    const lists = LocalShoppingListRepository();
    final id = await tester.runAsync(() => financeReceiptEntryId(receipt));
    await lists.saveLists([
      ShoppingList(
        id: 'groceries',
        receipt: ShoppingReceipt(
          id: id!,
          amount: receipt.amount,
          occurredOn: receipt.occurredOn,
        ),
        createdAt: DateTime(2026, 11, 27),
        updatedAt: DateTime(2026, 11, 27),
      ),
    ]);
    await tester.pumpWidget(testProviderScope(
        overrides: [
          financeRepositoryProvider.overrideWithValue(repository),
          shoppingListRepositoryProvider.overrideWithValue(lists),
          financeReceiptCaptureProvider.overrideWithValue(() async => receipt),
        ],
        child: MaterialApp(
          locale: const Locale('ru'),
          supportedLocales: const [Locale('ru'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const Scaffold(body: FinanceScreen()),
        )));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('finance_scan_receipt')));
    await tester.pumpAndSettle();

    expect(await repository.loadAll(), isEmpty);
    expect(find.text('Этот чек уже учтён в закупке'), findsOneWidget);
  });
}
