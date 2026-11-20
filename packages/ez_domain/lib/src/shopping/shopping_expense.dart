import 'package:decimal/decimal.dart';

import '../finance/finance_entry.dart';
import 'shopping_list.dart';

/// Подтвердить можно закупку, в которой что-то куплено за деньги.
bool canConfirmShopping(ShoppingList list) => list.total > Decimal.zero;

/// Расход в финансах, который заводит подтверждённая закупка.
///
/// Сумма — купленное с ценой, день — день закупки, а без него — день
/// подтверждения. Повторное подтверждение после правки цен переписывает тот
/// же расход: его идентификатор выводится из закупки, и второй не появится.
FinanceEntry shoppingExpense(
  ShoppingList list, {
  required String category,
  required String currencyCode,
  required DateTime now,
  DateTime? createdAt,
}) {
  if (!canConfirmShopping(list)) {
    throw StateError('Nothing bought in shopping list ${list.id}');
  }
  final bought = [for (final item in list.boughtItems) item.name].join(', ');
  final planned = list.plannedOn ?? now;
  return FinanceEntry(
    id: list.expenseId,
    kind: FinanceEntryKind.expense,
    amount: list.total.toString(),
    currencyCode: currencyCode,
    category: category,
    description: list.title.isEmpty ? bought : '${list.title}: $bought',
    occurredOn: DateTime(planned.year, planned.month, planned.day),
    createdAt: createdAt ?? now,
    updatedAt: now,
  );
}
