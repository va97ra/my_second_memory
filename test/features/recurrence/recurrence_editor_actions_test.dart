import 'dart:convert';

import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/app/app.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/state/memory_items_controller.dart';
import 'package:ezhednevnik_v2/src/features/recurrence/recurrence.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:ezhednevnik_v2/src/features/shift_schedules/shift_schedules.dart';
import 'package:ezhednevnik_v2/src/navigation/app_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();

  testWidgets(
      'clearing repeat on a later occurrence keeps editor open with unsaved text',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 860));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final start = DateTime(2026, 3, 12);
    final mayDate = DateTime(2026, 5, 12);
    final origin = MemoryItem(
      id: 'origin',
      type: MemoryType.task,
      title: 'Оплатить счёт',
      body: 'Оплатить счёт',
      memoryDate: start,
      createdAt: start,
      updatedAt: start,
      seriesId: 'series',
      repeatRule: RecurrenceFrequency.monthly.name,
    );
    final series = RecurrenceSeries(
      id: 'series',
      frequency: RecurrenceFrequency.monthly,
      template: origin,
      startDate: start,
      originItemId: 'origin',
      createdAt: start,
      updatedAt: start,
      historyThrough: DateTime(2026, 6, 1),
    );
    SharedPreferences.setMockInitialValues({
      LocalRecurrenceRepository.storageKey: jsonEncode([series.toJson()]),
      LocalRecurrenceExceptionRepository.storageKey: '[]',
    });
    final repo = EmptyMemoryRepository()..savedItems = [];

    await tester.pumpWidget(
      testProviderScope(
        overrides: [
          securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
          memoryRepositoryProvider.overrideWithValue(repo),
          shiftScheduleRepositoryProvider.overrideWithValue(
            FakeShiftScheduleRepository(),
          ),
        ],
        child: const EzhednevnikV2App(),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(EzhednevnikV2App)),
    );
    container.read(appRouterProvider).go(
          '/memory/item/${Uri.encodeComponent(occurrenceId(series.id, mayDate))}',
        );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Редактировать только эту запись'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).first,
      'Оплатить счёт без повтора',
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('memory_editor_menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Настроить повтор'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Не повторять'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('memory_editor_title')), findsOneWidget);
    expect(container.read(recurrenceSeriesControllerProvider), isEmpty);
    expect(repo.savedItems, hasLength(1));
    expect(repo.savedItems.single.id, 'origin');
    expect(repo.savedItems.single.body, 'Оплатить счёт без повтора');
    expect(repo.savedItems.single.seriesId, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'applyToFuture menu action includes unsaved text edits from the editor',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 860));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final start = DateTime(2026, 3, 12);
    final mayDate = DateTime(2026, 5, 12);
    final origin = MemoryItem(
      id: 'origin',
      type: MemoryType.task,
      title: 'Старый текст',
      body: 'Старый текст',
      memoryDate: start,
      createdAt: start,
      updatedAt: start,
      seriesId: 'series',
      repeatRule: RecurrenceFrequency.monthly.name,
    );
    final series = RecurrenceSeries(
      id: 'series',
      frequency: RecurrenceFrequency.monthly,
      template: origin,
      startDate: start,
      originItemId: 'origin',
      createdAt: start,
      updatedAt: start,
      historyThrough: DateTime(2026, 6, 1),
    );
    SharedPreferences.setMockInitialValues({
      LocalRecurrenceRepository.storageKey: jsonEncode([series.toJson()]),
      LocalRecurrenceExceptionRepository.storageKey: '[]',
    });
    final repo = EmptyMemoryRepository()..savedItems = [];

    await tester.pumpWidget(
      testProviderScope(
        overrides: [
          securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
          memoryRepositoryProvider.overrideWithValue(repo),
          shiftScheduleRepositoryProvider.overrideWithValue(
            FakeShiftScheduleRepository(),
          ),
        ],
        child: const EzhednevnikV2App(),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(EzhednevnikV2App)),
    );
    container.read(appRouterProvider).go(
          '/memory/item/${Uri.encodeComponent(occurrenceId(series.id, mayDate))}',
        );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Редактировать только эту запись'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).first,
      'Обновлено для будущих',
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('memory_editor_menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Применить к будущим'));
    await tester.pumpAndSettle();

    final replacement = container
        .read(recurrenceSeriesControllerProvider)
        .singleWhere((entry) => entry.id != series.id);
    expect(replacement.template.body, 'Обновлено для будущих');
    expect(tester.takeException(), isNull);
  });
}
