import 'dart:async';

import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ezhednevnik_v2/src/features/security/state/security_provider.dart';
import 'package:ezhednevnik_v2/src/features/security/ui/security_screen.dart';
import 'package:ezhednevnik_v2/src/features/security/ui/widgets/biometric_unlock_card.dart';
import 'package:ezhednevnik_v2/src/features/security/ui/widgets/security_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/widget_test_harness.dart';

class _Session extends SecuritySessionController {
  final requests = <String>[];
  final saved = Completer<void>();

  @override
  SecuritySessionState build() => const SecuritySessionState(
      setupCompleted: true, hasPin: true, isUnlocked: true);

  @override
  Future<void> setPin(String pin) {
    requests.add(pin);
    return requests.length == 1 ? saved.future : Future.value();
  }
}

void main() {
  useTestEnvironment();
  final strings = AppStrings(const Locale('ru'));
  Future<_Session> pump(
    WidgetTester tester, {
    double width = 360,
    double scale = 1,
    Brightness brightness = Brightness.light,
    double keyboard = 0,
    Widget child = const SecurityScreen(),
  }) async {
    final session = _Session();
    await tester.binding.setSurfaceSize(Size(width, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(testProviderScope(
      overrides: [securitySessionProvider.overrideWith(() => session)],
      child: MaterialApp(
        locale: const Locale('ru'),
        supportedLocales: AppStrings.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: buildNotebookTheme(brightness: brightness),
        builder: (context, content) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: const EdgeInsets.only(top: 24, bottom: 16),
            textScaler: TextScaler.linear(scale),
            viewInsets: EdgeInsets.only(bottom: keyboard),
          ),
          child: content!,
        ),
        home: child,
      ),
    ));
    await tester.pumpAndSettle();
    return session;
  }

  testWidgets(
      'PIN отправляется с клавиатуры один раз, после ошибки можно повторить',
      (tester) async {
    final session = await pump(tester);
    final field = find.byType(TextField);
    await tester.enterText(field, '0a123456789');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.tap(find.text(strings.changePin));
    await tester.pump();
    expect(session.requests, ['01234567']);
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(tester.widget<TextField>(field).enabled, isFalse);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    session.saved.completeError(StateError('storage unavailable'));
    await tester.pumpAndSettle();
    expect(find.text(strings.securityChangeFailed), findsOneWidget);
    expect(find.text(strings.pinSaved), findsNothing);
    expect(tester.widget<TextField>(field).enabled, isTrue);
    await tester.enterText(field, '4567');
    await tester.tap(find.text(strings.changePin));
    await tester.pumpAndSettle();
    expect(session.requests, ['01234567', '4567']);
    expect(find.text(strings.pinSaved), findsOneWidget);
    expect(find.text(strings.securityChangeFailed), findsNothing);
  });

  for (final brightness in Brightness.values) {
    for (final width in [320.0, 360.0, 600.0, 840.0]) {
      testWidgets('доступ к PIN при открытой клавиатуре · $width · $brightness',
          (tester) async {
        for (final scale in [1.0, 1.3, 2.0]) {
          await pump(tester,
              width: width,
              scale: scale,
              brightness: brightness,
              keyboard: 260);
          final button = find.text(strings.disablePin);
          await tester.ensureVisible(button);
          await tester.pumpAndSettle();
          expect(button.hitTestable(), findsOneWidget);
          await tester.tap(button);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          await tester.tap(find.text(strings.disablePin).last);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          expect(find.text(strings.currentPin), findsOneWidget);
          await tester.enterText(find.byType(TextField).last, '');
          await tester.testTextInput.receiveAction(TextInputAction.done);
          await tester.pumpAndSettle();
          expect(find.text(strings.currentPin), findsNothing);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        }
      });
      testWidgets('биометрия и запасной вход · $width · $brightness',
          (tester) async {
        for (final scale in [1.0, 1.3, 2.0]) {
          var requests = 0;
          var fallback = false;
          await pump(tester,
              width: width,
              scale: scale,
              brightness: brightness,
              child: SecurityScaffold(
                child: BiometricUnlockCard(
                    busy: false,
                    error: null,
                    onUnlock: () => requests++,
                    onShowPin: () => fallback = true),
              ));
          expect(find.text(strings.appTitle), findsOneWidget);
          expect(find.text(strings.confirmSignIn), findsOneWidget);
          final pin = find.text(strings.unlockWithPin);
          await tester.ensureVisible(pin);
          await tester.pumpAndSettle();
          await tester.tap(pin);
          expect(requests, 1);
          expect(fallback, isTrue);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        }
      });
    }
  }
}
