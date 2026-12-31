import 'package:ez_domain/ez_domain.dart';

import '../security/encrypted_entity_list_store.dart';
import '../security/encrypted_json_store.dart';
import '../security/secure_entity_backend.dart';
import '../storage/local_entity_list_store.dart';
import 'finance_budget_format.dart';

abstract interface class FinanceBudgetRepository {
  Future<List<FinanceBudget>> loadBudgets();

  Future<void> saveBudgets(List<FinanceBudget> budgets);
}

class LocalFinanceBudgetRepository implements FinanceBudgetRepository {
  const LocalFinanceBudgetRepository();

  static const _store = LocalEntityListStore(financeBudgetFormat);

  @override
  Future<List<FinanceBudget>> loadBudgets() => _store.loadAll();

  @override
  Future<void> saveBudgets(List<FinanceBudget> budgets) =>
      _store.saveAll(budgets);
}

class EncryptedFinanceBudgetRepository implements FinanceBudgetRepository {
  const EncryptedFinanceBudgetRepository({
    required this.store,
    this.plainRepository,
    this.backend,
  });

  final EncryptedJsonStore store;
  final FinanceBudgetRepository? plainRepository;
  final SecureEntityBackend? backend;

  EncryptedEntityListStore<FinanceBudget> get _list => EncryptedEntityListStore(
        format: financeBudgetFormat,
        store: store,
        loadPlain: plainRepository?.loadBudgets,
        savePlain: plainRepository?.saveBudgets,
        backend: backend,
      );

  @override
  Future<List<FinanceBudget>> loadBudgets() => _list.loadAll();

  @override
  Future<void> saveBudgets(List<FinanceBudget> budgets) =>
      _list.saveAll(budgets);
}
