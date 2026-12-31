import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final date = DateTime(2026, 12, 20);
  final budget = FinanceBudget(
    id: 'trip',
    name: 'Поездка',
    amount: '30000',
    currencyCode: 'RUB',
    createdAt: date,
    updatedAt: date,
  );

  FinanceEntry entry(
    String category,
    String amount, {
    FinanceEntryKind kind = FinanceEntryKind.expense,
    String currency = 'RUB',
  }) =>
      FinanceEntry(
        id: '$category-$amount',
        kind: kind,
        amount: amount,
        currencyCode: currency,
        category: category,
        occurredOn: date,
        createdAt: date,
        updatedAt: date,
        budgetId: 'trip',
      );

  test('a budget counts what is spent, on what and how much is left', () {
    final progress = FinanceBudgetProgress.of(budget, [
      entry('Билеты', '12400.50'),
      entry('Еда', '1000'),
      entry('Билеты', '600'),
    ]);

    expect(progress.spent.toString(), '14000.5');
    expect(progress.remaining.toString(), '15999.5');
    expect(progress.categories.map((item) => item.name), ['Билеты', 'Еда']);
    expect(progress.categories.first.amount.toString(), '13000.5');
    expect(progress.isOverspent, isFalse);
    expect(progress.usedShare, closeTo(0.4667, 0.0001));
  });

  test('a refund goes back to the budget and is not counted as an expense', () {
    final progress = FinanceBudgetProgress.of(budget, [
      entry('Билеты', '10000'),
      entry('Возврат', '4000', kind: FinanceEntryKind.income),
    ]);

    expect(progress.spent.toString(), '10000');
    expect(progress.returned.toString(), '4000');
    expect(progress.used.toString(), '6000');
    expect(progress.remaining.toString(), '24000');
    expect(progress.categories, hasLength(1));
  });

  test('overspending and another currency are told apart', () {
    final progress = FinanceBudgetProgress.of(budget, [
      entry('Билеты', '31000'),
      entry('Отель', '500', currency: 'USD'),
    ]);

    expect(progress.isOverspent, isTrue);
    expect(progress.remaining.toString(), '-1000');
    expect(progress.usedShare, 1);
    expect(progress.entries, hasLength(1));
  });

  test('an untouched budget is whole', () {
    final progress = FinanceBudgetProgress.of(budget, const []);

    expect(progress.remaining.toString(), '30000');
    expect(progress.usedShare, 0);
    expect(progress.categories, isEmpty);
  });

  test('budget and its link survive the trip through json', () {
    final restored = FinanceBudget.fromJson(budget.toJson());
    expect(restored.name, 'Поездка');
    expect(restored.amount, '30000');
    expect(restored.createdAt.isAtSameMomentAs(date), isTrue);

    final linked = FinanceEntry.fromJson(entry('Еда', '10').toJson());
    expect(linked.budgetId, 'trip');
    // Операция без лимита выглядит в копии и в облаке как раньше.
    final free = FinanceEntry(
      id: 'free',
      kind: FinanceEntryKind.expense,
      amount: '10',
      currencyCode: 'RUB',
      category: 'Еда',
      occurredOn: date,
      createdAt: date,
      updatedAt: date,
    );
    expect(free.toJson(), isNot(contains('budgetId')));
    expect(FinanceEntry.fromJson(free.toJson()).budgetId, isNull);
  });

  test('a new entry opens on a day of the month on the screen', () {
    final now = DateTime(2026, 12, 30, 14);
    DateTime opened(DateTime month) =>
        defaultFinanceEntryDate(month: month, now: now);

    expect(opened(DateTime(2026, 12)), DateTime(2026, 12, 30));
    expect(opened(DateTime(2026, 11)), DateTime(2026, 11, 30));
    expect(opened(DateTime(2026, 2)), DateTime(2026, 2, 28));
    expect(opened(DateTime(2027)), DateTime(2027));
  });
}
