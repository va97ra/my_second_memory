import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/accounts/state/accounts_controller.dart';
import 'package:ezhednevnik_v2/src/features/accounts/ui/widgets/account_card.dart';
import 'package:ezhednevnik_v2/src/features/accounts/ui/widgets/account_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/widget_test_harness.dart';

/// Прокрутка только двигает карточки: собирать заново уже собранные нельзя,
/// иначе при длинном списке кадры не успевают.
void main() {
  useTestEnvironment();

  testWidgets('листание собирает только новые карточки', (tester) async {
    final now = DateTime(2026, 12, 31);
    final ids = [for (var i = 0; i < 60; i++) 'a$i'];
    await tester.pumpWidget(testProviderScope(
      overrides: [
        for (final id in ids)
          accountByIdProvider(id).overrideWithValue(AccountItem(
            id: id,
            serviceName: 'Сервис $id',
            login: 'login',
            password: 'password',
            createdAt: now,
            updatedAt: now,
          )),
      ],
      child: MaterialApp(
        theme: buildAppTheme(brightness: Brightness.light),
        home: Scaffold(
          body: CustomScrollView(slivers: [AccountGrid(accountIds: ids)]),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final seen = {
      for (final card in tester.widgetList<AccountCard>(
        find.byType(AccountCard, skipOffstage: false),
      ))
        card.accountId: card,
    };
    final scroll = await tester.startGesture(const Offset(200, 500));
    await scroll.moveBy(const Offset(0, -30));
    for (var i = 0; i < 6; i++) {
      await scroll.moveBy(const Offset(0, -5));
      await tester.pump();
    }
    final shown = tester.widgetList<AccountCard>(
      find.byType(AccountCard, skipOffstage: false),
    );
    final again = [
      for (final card in shown)
        if (seen[card.accountId] case final old? when !identical(old, card))
          card.accountId,
    ];
    expect(again, isEmpty);
    await scroll.up();
    await tester.pumpAndSettle();
  });
}
