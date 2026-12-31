import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/finance/ui/widgets/finance_month_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();

  // Перенос строки — не исключение, поэтому проверка «нет переполнения» его
  // пропускала: кнопка спокойно уезжала на вторую строку и висела там одна.
  // Здесь проверяется то, что видно глазом: месяц и обе стрелки в одном ряду.
  for (final width in [320.0, 360.0, 411.0, 600.0, 840.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets(
          'the finance header keeps its size at ${width}px and ${scale}x',
          (tester) async {
        addTearDown(() => tester.binding.setSurfaceSize(null));
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await tester.binding.setSurfaceSize(Size(width, 900));
        await _pump(tester);

        expect(tester.takeException(), isNull);
        final card = tester.getRect(
          find.byKey(const ValueKey('finance_header_card')),
        );
        expect(card.height, greaterThanOrEqualTo(notebookHeaderHeight));
        final previous = tester.getRect(
          find.byKey(const ValueKey('finance_previous_month')),
        );
        final next = tester.getRect(
          find.byKey(const ValueKey('finance_next_month')),
        );
        expect(next.top, previous.top);
        for (final button in [previous, next]) {
          // Дробное место шапки даёт погрешность в последнем знаке.
          expect(button.width, moreOrLessEquals(44, epsilon: 0.01));
          expect(button.height, moreOrLessEquals(44, epsilon: 0.01));
          expect(card.contains(button.center), isTrue);
        }
        final title = tester.getRect(find.text('Сентябрь 2025'));
        expect(title.right, lessThanOrEqualTo(previous.left));
      });
    }
  }
}

/// В августе ушло 900, в сентябре — 200: самая длинная живая строка.
final _less = FinanceSpendingChange.of(
  [
    _expense('before', '900', DateTime(2026, 8, 5)),
    _expense('now', '200', DateTime(2026, 9, 5)),
  ],
  month: DateTime(2026, 9),
  today: DateTime(2026, 9, 30),
);

FinanceEntry _expense(String id, String amount, DateTime day) => FinanceEntry(
      id: id,
      kind: FinanceEntryKind.expense,
      amount: amount,
      currencyCode: 'RUB',
      category: 'Еда',
      occurredOn: day,
      createdAt: day,
      updatedAt: day,
    );

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(
    testProviderScope(
      child: MaterialApp(
        locale: const Locale('ru'),
        supportedLocales: const [Locale('ru'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: FinanceMonthHeader(
            currency: 'RUB',
            month: DateTime(2025, 9),
            spendingChange: _less,
            onMonthDelta: (_) {},
            onSearch: () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
