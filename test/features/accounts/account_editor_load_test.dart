import 'dart:async';

import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/accounts/state/accounts_controller.dart';
import 'package:ezhednevnik_v2/src/features/accounts/ui/account_editor_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/widget_test_harness.dart';

class _DelayedAccountRepository implements AccountRepository {
  _DelayedAccountRepository(this.items);

  List<AccountItem> items;
  bool refuse = false;
  int writes = 0;
  final gate = Completer<void>();

  @override
  Future<List<AccountItem>> loadAccounts() async {
    await gate.future;
    return items;
  }

  @override
  Future<void> saveAccounts(List<AccountItem> accounts) async {
    writes++;
    if (refuse) throw StateError('full');
    items = accounts;
  }
}

void main() {
  useTestEnvironment();

  testWidgets(
      'AccountEditorScreen waits for accounts to load before populating',
      (tester) async {
    final now = DateTime(2026, 7, 7);
    final repo = _DelayedAccountRepository([
      AccountItem(
        id: 'acc-1',
        serviceName: 'Почта',
        login: 'user',
        password: 'secret',
        createdAt: now,
        updatedAt: now,
      ),
    ]);

    final router = GoRouter(initialLocation: '/edit', routes: [
      GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(body: Text('Список')),
          routes: [
            GoRoute(
                path: 'edit',
                builder: (context, state) =>
                    const AccountEditorScreen(accountId: 'acc-1')),
          ]),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      testProviderScope(
        overrides: [accountRepositoryProvider.overrideWithValue(repo)],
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

    expect(find.widgetWithText(TextField, 'Почта'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'user'), findsOneWidget);
    await tester.enterText(
        find.widgetWithText(TextField, 'Почта'), 'Рабочая почта');
    repo.refuse = true;
    final save = find.byKey(const ValueKey('account_save'));
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Ошибка сохранения'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Рабочая почта'), findsOneWidget);
    expect(repo.items.single.serviceName, 'Почта');
    repo.refuse = false;
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Список'), findsOneWidget);
    expect(repo.writes, 2);
    expect(repo.items.single.serviceName, 'Рабочая почта');
    expect(repo.items.single.id, 'acc-1');
  });
}
