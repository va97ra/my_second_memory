import 'package:decimal/decimal.dart';

import '../finance/finance_entry.dart';
import 'shopping_list.dart';

/// Подтвердить можно закупку, в которой что-то куплено за деньги или к
/// которой приложен чек.
bool canConfirmShopping(ShoppingList list) => list.spent > Decimal.zero;

/// Расход в финансах, который заводит подтверждённая закупка.
///
/// Сумма — по чеку, а без него купленное с ценой. День — день чека, затем
/// день закупки, а без них — день подтверждения. Повторное подтверждение после
/// правки цен переписывает тот же расход: его идентификатор выводится из
/// закупки, и второй не появится. [budgetId] — лимит, который этому расходу
/// уже назначили в финансах: переписанный расход из лимита не выпадает.
FinanceEntry shoppingExpense(
  ShoppingList list, {
  required String category,
  required String currencyCode,
  required DateTime now,
  DateTime? createdAt,
  String? budgetId,
}) {
  if (!canConfirmShopping(list)) {
    throw StateError('Nothing bought in shopping list ${list.id}');
  }
  final bought = [for (final item in list.boughtItems) item.name].join(', ');
  final planned =
      list.receipt?.occurredOn ?? list.plannedOn ?? list.confirmedAt ?? now;
  return FinanceEntry(
    id: list.expenseId,
    kind: FinanceEntryKind.expense,
    amount: list.spent.toString(),
    currencyCode: currencyCode,
    category: category,
    description: list.title.isEmpty ? bought : '${list.title}: $bought',
    occurredOn: DateTime(planned.year, planned.month, planned.day),
    createdAt: createdAt ?? now,
    updatedAt: now,
    budgetId: budgetId,
  );
}
