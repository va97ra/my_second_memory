import 'dart:async';

import 'package:ezhednevnik_v2/src/app/app.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:ezhednevnik_v2/src/features/settings/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/widget_test_harness.dart';

class _PendingPin extends SecuritySessionController {
  final result = Completer<void>();
  int attempts = 0;

  @override
  Future<void> setPin(String pin) {
    attempts++;
    return result.future;
  }
}

void main() {
  useTestEnvironment();

  Future<_PendingPin> start(WidgetTester tester, {required bool direct}) async {
    final session = _PendingPin();
    await tester.pumpWidget(testProviderScope(
      overrides: [
        securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
        securitySessionProvider.overrideWith(() => session),
      ],
      child: const EzhednevnikV2App(),
    ));
    await tester.pumpAndSettle();
    await openTab(tester, 'settings');
    if (direct) {
      tester.element(find.byType(SettingsScreen)).go('/security');
    } else {
      await tester.tap(find.byKey(const ValueKey('settings_pin')));
    }
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(SecurityScreen)).canPop(), !direct);
    await tester.enterText(find.byType(TextField), '1234');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(session.attempts, 1);
    return session;
  }

  for (final direct in [false, true]) {
    final path = direct ? 'по прямой ссылке' : 'из настроек';
    testWidgets('возврат во время сохранения PIN $path', (tester) async {
      final session = await start(tester, direct: direct);
      await pressSystemBack(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(SecurityScreen), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('app_back')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(SecurityScreen), findsOneWidget);
      session.result.complete();
      await tester.pumpAndSettle();
      expect(find.text('PIN сохранен'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('app_back')));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('панели не прерывают сохранение PIN, после ошибки доступны',
      (tester) async {
    final session = await start(tester, direct: false);
    for (final key in ['bottom_notes', 'top_accounts']) {
      await tester.tap(find.byKey(ValueKey(key)), warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.byType(SecurityScreen), findsOneWidget, reason: key);
    }
    session.result.completeError(StateError('no space'));
    await tester.pumpAndSettle();
    expect(find.byType(SecurityScreen), findsOneWidget);
    await openTab(tester, 'notes');
    expect(find.byKey(const ValueKey('notes_add')), findsOneWidget);
    expect(session.attempts, 1);
  });
}
