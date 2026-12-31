import 'package:ezhednevnik_v2/src/app/app.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/memory_items.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();

  testWidgets(
      'Плюс в прошедшем дне сохраняет запись без времени именно на этот день',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = EmptyMemoryRepository();
    final today = DateTime.now();
    final day = DateTime(today.year, today.month - 1, 15);
    final dayKey = DateFormat('yyyy-MM-dd').format(day);
    final menu = find.byKey(const ValueKey('memory_editor_menu'));
    final add = find.byKey(const ValueKey('calendar_day_add'));
    Future<void> tap(Finder target) async {
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(testProviderScope(
      overrides: [
        securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
        memoryRepositoryProvider.overrideWithValue(repo),
      ],
      child: const EzhednevnikV2App(),
    ));
    await tester.pumpAndSettle();
    await openTab(tester, 'calendar');
    await tap(find.byKey(const ValueKey('calendar_previous_month')));
    await tap(find.byKey(ValueKey('calendar_day_$dayKey')));
    expect(add, findsOneWidget);
    expect(tester.getSize(add).shortestSide, greaterThanOrEqualTo(44));
    await tap(add);
    final date = DateFormat('d MMM y', 'ru').format(day);
    final status = find.byKey(const ValueKey('memory_save_status'));
    expect(tester.widget<Text>(status).data, date);
    expect(repo.savedItems, isEmpty);
    await tap(menu);
    // Дата уже стоит в шапке, в меню она вторая.
    expect(find.text('Дата'), findsOneWidget);
    expect(find.text(date), findsNWidgets(2));
    expect(find.text('Время'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    const body = 'Поверка счётчика #коммуналка';
    await tester.enterText(find.widgetWithText(TextFormField, 'Запись'), body);
    await tester.pump();
    expect(tester.widget<Text>(status).data, 'Сохраняю');
    expect(repo.savedItems, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    final item = repo.savedItems.single;
    expect(item.memoryDate, day);
    expect(item.timeMinutes, isNull);
    expect(item.isUndated, isFalse);
    expect(item.remindAt, isNull);
    expect(find.text('Сохранено'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(add, findsOneWidget);
    await tap(find.text(body));
    expect(find.text(body), findsOneWidget);
    expect(repo.savedItems.single.id, item.id);
    expect(tester.takeException(), isNull);
  });
}
