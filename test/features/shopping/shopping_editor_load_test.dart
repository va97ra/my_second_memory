import 'dart:async';

import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/shopping/state/shopping_lists_controller.dart';
import 'package:ezhednevnik_v2/src/features/shopping/ui/shopping_editor_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/widget_test_harness.dart';

class _DelayedShoppingRepository implements ShoppingListRepository {
  _DelayedShoppingRepository(this.lists);

  List<ShoppingList> lists;
  final gate = Completer<void>();

  @override
  Future<List<ShoppingList>> loadLists() async {
    await gate.future;
    return lists;
  }

  @override
  Future<void> saveLists(List<ShoppingList> lists) async {
    this.lists = lists;
  }
}

void main() {
  useTestEnvironment();

  testWidgets('ShoppingEditorScreen waits for lists to load before editing',
      (tester) async {
    final day = DateTime(2026, 11, 20);
    final repo = _DelayedShoppingRepository([
      ShoppingList(
        id: 'shop-1',
        title: 'Рынок',
        plannedOn: day,
        items: [ShoppingItem(id: 'milk', name: 'Молоко', createdAt: day)],
        createdAt: day,
        updatedAt: day,
      ),
    ]);

    await tester.pumpWidget(
      testProviderScope(
        overrides: [shoppingListRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(
          locale: Locale('ru'),
          supportedLocales: [Locale('ru'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: ShoppingEditorScreen(listId: 'shop-1'),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repo.gate.complete();
    await tester.pumpAndSettle();

    expect(find.text('Рынок'), findsOneWidget);
    expect(find.text('Молоко'), findsOneWidget);
  });
}
