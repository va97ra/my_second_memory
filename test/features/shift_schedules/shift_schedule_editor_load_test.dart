import 'dart:async';

import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/shift_schedules/state/shift_schedules_controller.dart';
import 'package:ezhednevnik_v2/src/features/shift_schedules/ui/shift_schedule_editor_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/widget_test_harness.dart';

class _DelayedShiftRepository implements ShiftScheduleRepository {
  _DelayedShiftRepository(this.schedules);

  List<ShiftSchedule> schedules;
  final gate = Completer<void>();

  @override
  Future<List<ShiftSchedule>> loadSchedules() async {
    await gate.future;
    return schedules;
  }

  @override
  Future<void> saveSchedules(List<ShiftSchedule> schedules) async {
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

    await tester.pumpWidget(
      testProviderScope(
        overrides: [shiftScheduleRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(
          locale: Locale('ru'),
          supportedLocales: [Locale('ru'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: ShiftScheduleEditorScreen(scheduleId: 'shift-1'),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repo.gate.complete();
    await tester.pumpAndSettle();

    expect(find.text('Завод'), findsOneWidget);
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(repo.schedules, hasLength(1));
    expect(repo.schedules.single.id, 'shift-1');
  });
}
