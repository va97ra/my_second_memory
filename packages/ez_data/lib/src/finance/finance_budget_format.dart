import 'package:ez_domain/ez_domain.dart';

import '../storage/entity_list_format.dart';

/// Как лимиты лежат на устройстве.
const financeBudgetFormat = EntityListFormat<FinanceBudget>(
  plainKey: 'finance_budgets_v1',
  encryptedKey: 'encrypted_finance_budgets_v1',
  entityKind: 'finance_budget',
  idOf: _idOf,
  toJson: _toJson,
  fromJson: FinanceBudget.fromJson,
);

String _idOf(FinanceBudget budget) => budget.id;

Map<String, Object?> _toJson(FinanceBudget budget) => budget.toJson();
