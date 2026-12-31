import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  FinanceEntry entry(
    DateTime day,
    String amount, [
    FinanceEntryKind kind = FinanceEntryKind.expense,
  ]) =>
      FinanceEntry(
        id: '$day$amount',
        kind: kind,
        amount: amount,
        currencyCode: 'RUB',
        category: 'Еда',
        occurredOn: day,
        createdAt: day,
        updatedAt: day,
      );

  final december = DateTime(2026, 12);

  test('идущий месяц сравнивается с той же частью прошлого', () {
    final change = FinanceSpendingChange.of(
      [
        entry(DateTime(2026, 11, 5), '100'),
        entry(DateTime(2026, 11, 25), '900'),
        entry(DateTime(2026, 12, 9), '150.5'),
      ],
      month: december,
      today: DateTime(2026, 12, 10),
    )!;
    expect(change.isMore, isTrue);
    expect(change.amount, '51');
  });

  test('прошедший месяц сравнивается целиком', () {
    final change = FinanceSpendingChange.of(
      [
        entry(DateTime(2026, 11, 5), '100'),
        entry(DateTime(2026, 11, 25), '900'),
        entry(DateTime(2026, 12, 9), '150.5'),
      ],
      month: december,
      today: DateTime(2027, 1, 3),
    )!;
    expect(change.isMore, isFalse);
    expect(change.amount, '850');
  });

  test('январь сравнивается с декабрём прошлого года, доходы не в счёт', () {
    final change = FinanceSpendingChange.of(
      [
        entry(DateTime(2026, 12, 2), '70'),
        entry(DateTime(2027, 1, 2), '70'),
        entry(DateTime(2027, 1, 2), '5000', FinanceEntryKind.income),
      ],
      month: DateTime(2027),
      today: DateTime(2027, 1, 31),
    )!;
    expect(change.isSame, isTrue);
  });

  test('сравнивать не с чем — сравнения нет', () {
    expect(
      FinanceSpendingChange.of(
        [entry(DateTime(2026, 12, 2), '70')],
        month: december,
        today: DateTime(2026, 12, 30),
      ),
      isNull,
    );
    expect(
      FinanceSpendingChange.of(
        [entry(DateTime(2026, 12, 2), '70')],
        month: DateTime(2027),
        today: DateTime(2026, 12, 30),
      ),
      isNull,
      reason: 'месяц ещё не начался',
    );
  });
}
