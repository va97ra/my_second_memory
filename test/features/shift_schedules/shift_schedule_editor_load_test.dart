import 'dart:async';

import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/shift_schedules/state/shift_schedules_controller.dart';
import 'package:ezhednevnik_v2/src/features/shift_schedules/ui/shift_schedule_editor_screen.dart';
import 'package:ezhednevnik_v2/src/navigation/app_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/provider_test_support.dart';
import '../../support/widget_test_harness.dart';

class _DelayedShiftRepository implements ShiftScheduleRepository {
  _DelayedShiftRepository(this.schedules);

  List<ShiftSchedule> schedules;
  bool refuse = false;
  int writes = 0;
  final gate = Completer<void>();

  @override
  Future<List<ShiftSchedule>> loadSchedules() async {
    await gate.future;
    return schedules;
  }

  @override
  Future<void> saveSchedules(List<ShiftSchedule> schedules) async {
    writes++;
    if (refuse) throw StateError('no space');
    this.schedules = schedules;
  }
}

void main() {
  useTestEnvironment();

  testWidgets(
      'ShiftScheduleEditorScreen waits for schedules to load before editing',
      (tester) async {
    final now = DateTime(2026, 7, 7);
    final repo = _DelayedShiftRepository([
      ShiftSchedule(
        id: 'shift-1',
        organizationName: 'Завод',
        colorValue: 0xFF1976D2,
        startDate: now,
        workDays: 2,
        restDays: 2,
        updatedAt: now,
      ),
    ]);

    final app = testContainer(overrides: [
      shiftScheduleRepositoryProvider.overrideWithValue(repo),
    ]);
    final router = app.read(appRouterProvider);
    addTearDown(router.dispose);
    router.go('/settings/shifts/item/shift-1');
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: app,
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('ru'),
          supportedLocales: const [Locale('ru'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repo.gate.complete();
    await tester.pumpAndSettle();

    expect(find.text('Завод'), findsOneWidget);
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Завод'), 'Новая смена');
    repo.refuse = true;
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Ошибка сохранения'), findsOneWidget);
    expect(find.text('Новая смена'), findsOneWidget);
    expect(repo.schedules.single.organizationName, 'Завод');
    repo.refuse = false;
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(repo.writes, 2);
    expect(repo.schedules, hasLength(1));
    expect(repo.schedules.single.id, 'shift-1');
    expect(repo.schedules.single.organizationName, 'Новая смена');
    expect(find.byType(ShiftScheduleEditorScreen), findsNothing);
    expect(router.routeInformationProvider.value.uri.path, '/settings/shifts');
  });
}
