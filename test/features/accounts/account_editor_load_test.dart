import 'dart:async';

import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/accounts/state/accounts_controller.dart';
import 'package:ezhednevnik_v2/src/features/accounts/ui/account_editor_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/widget_test_harness.dart';

class _DelayedAccountRepository implements AccountRepository {
  _DelayedAccountRepository(this.items);

  final List<AccountItem> items;
  final gate = Completer<void>();

  @override
  Future<List<AccountItem>> loadAccounts() async {
    await gate.future;
    return items;
  }

  @override
  Future<void> saveAccounts(List<AccountItem> accounts) async {}
}

void main() {
  useTestEnvironment();

  testWidgets('AccountEditorScreen waits for accounts to load before populating',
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

    await tester.pumpWidget(
      testProviderScope(
        overrides: [accountRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(
          locale: Locale('ru'),
          supportedLocales: [Locale('ru'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: AccountEditorScreen(accountId: 'acc-1'),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repo.gate.complete();
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, 'Почта'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'user'), findsOneWidget);
  });
}
