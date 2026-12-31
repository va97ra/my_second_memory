import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/app/app.dart';
import 'package:ezhednevnik_v2/src/features/finance/finance.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/memory_items.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:ezhednevnik_v2/src/features/shift_schedules/shift_schedules.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/backup_test_support.dart';
import '../../support/widget_test_harness.dart';

Finder keyed(String key) => find.byKey(ValueKey(key));

Future<void> press(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> enterQuery(WidgetTester tester, String query) async {
  await tester.enterText(keyed('feed_search_field'), query);
  await tester.pumpAndSettle();
}

String queryText(WidgetTester tester) =>
    tester.widget<TextField>(keyed('feed_search_field')).controller!.text;

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(keyed('feed_search_field')));

final searchDate = DateTime(2026, 12, 15);

FinanceEntry transaction(
  String id,
  String amount, {
  String category = 'Квартира',
  String description = 'Платёж #коммуналка',
  String currency = 'RUB',
  int month = 12,
  bool income = false,
}) =>
    FinanceEntry(
        id: id,
        kind: income ? FinanceEntryKind.income : FinanceEntryKind.expense,
        amount: amount,
        currencyCode: currency,
        category: category,
        description: description,
        occurredOn: DateTime(2026, month, 15),
        createdAt: searchDate,
        updatedAt: searchDate);

MemoryItem record(String id, String body,
        {bool undated = true, MemoryStatus status = MemoryStatus.active}) =>
    MemoryItem(
        id: id,
        type: MemoryType.note,
        title: memoryTitleFromRecord(body, MemoryType.note, 'ru'),
        body: body,
        isUndated: undated,
        status: status,
        createdAt: searchDate,
        updatedAt: searchDate,
        memoryDate: searchDate);

/// Где открыта лупа.
enum SearchPage { feed, notes, finance }

Future<void> openSearch(
  WidgetTester tester,
  SearchPage page, {
  Size size = const Size(411, 891),
  List<MemoryItem> records = const [],
  List<ShiftSchedule> schedules = const [],
  FakeFinanceRepository? finance,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(testProviderScope(
    overrides: [
      shiftScheduleRepositoryProvider
          .overrideWithValue(FakeShiftScheduleRepository(schedules)),
      securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
      memoryRepositoryProvider
          .overrideWithValue(EmptyMemoryRepository()..savedItems = records),
      financeRepositoryProvider
          .overrideWithValue(finance ?? FakeFinanceRepository([])),
    ],
    child: const EzhednevnikV2App(),
  ));
  await tester.pumpAndSettle();
  if (page == SearchPage.finance) {
    await tester.tap(keyed('top_finance'));
    await tester.pumpAndSettle();
    await tester.tap(keyed('finance_search'));
  } else {
    await openTab(tester, page.name);
    await tester.tap(keyed('feed_search'));
  }
  await tester.pumpAndSettle();
}
