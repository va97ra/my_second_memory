import 'package:ez_data/ez_data.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/shopping/shopping.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();

  for (final brightness in Brightness.values) {
    testWidgets('итог без минуса справа в теме ${brightness.name}',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 620));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final day = DateTime(2026, 11, 28);
      const repository = LocalShoppingListRepository();
      await repository.saveLists([
        ShoppingList(
          id: 'receipt',
          items: [
            ShoppingItem(
              id: 'bread',
              name: 'Хлеб',
              price: '989',
              bought: true,
              createdAt: day,
            ),
          ],
          currencyCode: 'RUB',
          confirmedAt: day,
          createdAt: day,
          updatedAt: day,
        ),
      ]);

      final theme = buildNotebookTheme(brightness: brightness);
      await tester.pumpWidget(testProviderScope(
        overrides: [
          shoppingListRepositoryProvider.overrideWithValue(repository)
        ],
        child: MaterialApp(
          theme: theme,
          locale: const Locale('ru'),
          supportedLocales: const [Locale('ru'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const ShoppingScreen(),
        ),
      ));
      await tester.pumpAndSettle();

      final card = find.byKey(const ValueKey('shopping_card_receipt'));
      final total = find.descendant(
        of: card,
        matching: find.byKey(const ValueKey('shopping_confirmed_card_total')),
      );
      expect(total, findsOneWidget);
      final text = tester.widget<Text>(total);
      expect(text.data, 'Итого 989\u00A0₽');
      expect(text.style?.color, theme.colorScheme.onSurface);
      expect(text.textAlign, TextAlign.end);
      expect(
          tester.getBottomRight(total).dx, tester.getBottomRight(card).dx - 10);
      expect(tester.takeException(), isNull);
    });
  }
}
