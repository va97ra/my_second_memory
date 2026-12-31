import 'package:drift/native.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_data/ez_data_io.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/app/local_storage_scope_provider.dart';
import 'package:ezhednevnik_v2/src/features/finance/finance.dart';
import 'package:ezhednevnik_v2/src/features/shopping/shopping.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/local_storage_test_support.dart';
import '../support/provider_test_support.dart';

void main() {
  for (final pin in [false, true]) {
    test(
        'SQLite откатывает закупку и расход при отказе внутри транзакции (PIN $pin)',
        () async {
      SharedPreferences.setMockInitialValues({});
      final db = AppDatabase(NativeDatabase.memory());
      final storage = TestLocalStorage(db);
      final day = DateTime(2026, 11, 20);
      final trip =
          ShoppingList(id: 'food', createdAt: day, updatedAt: day, items: [
        ShoppingItem(
            id: 'juice',
            name: 'Сок',
            price: '27.9',
            bought: true,
            createdAt: day),
      ]);
      ShoppingListRepository lists = const LocalShoppingListRepository();
      FinanceRepository ledger = storage.financeRepository;
      if (pin) {
        final cipher =
            await AppCipher.fromPin(pin: '4321', salt: List<int>.filled(16, 9));
        addTearDown(cipher.destroy);
        final secure = EncryptedJsonStore(cipher: cipher);
        lists = EncryptedShoppingListRepository(
            store: secure, backend: storage.secureEntityBackend);
        ledger = EncryptedFinanceRepository(
            store: secure, backend: storage.secureEntityBackend);
      }
      final c = testContainer(overrides: [
        localStorageScopeProvider.overrideWithValue(storage),
        shoppingListRepositoryProvider.overrideWithValue(lists),
        financeRepositoryProvider.overrideWithValue(ledger),
      ]);
      addTearDown(storage.close);
      final shop = c.read(shoppingListsControllerProvider.notifier);
      await shop.save(trip);
      final table = pin
          ? db.secureEntities.actualTableName
          : db.financeEntries.actualTableName;
      final condition = pin
          ? "WHEN NEW.kind = '${EncryptedFinanceRepository.entityKind}'"
          : '';
      await db.customStatement(
          "CREATE TRIGGER reject_expense BEFORE INSERT ON $table $condition BEGIN SELECT RAISE(ABORT, 'blocked expense'); END");
      Future<void> confirm() =>
          shop.confirm(trip.id, category: 'Еда', currencyCode: 'RUB');
      await expectLater(
          confirm(),
          throwsA(predicate<Object>(
              (e) => e.toString().contains('blocked expense'))));
      expect((await lists.loadLists()).single.isConfirmed, isFalse);
      expect(shop.state.single.isConfirmed, isFalse);
      expect(await ledger.loadAll(), isEmpty);
      expect(c.read(financeControllerProvider), isEmpty);
      await db.customStatement('DROP TRIGGER reject_expense');
      await confirm();
      expect((await ledger.loadAll()).single.amount, '27.9');
      expect((await lists.loadLists()).single.isConfirmed, isTrue);
      expect(c.read(financeControllerProvider).single.id, trip.expenseId);
      final onDelete = pin
          ? "WHEN OLD.kind = '${EncryptedFinanceRepository.entityKind}'"
          : '';
      await db.customStatement(
          "CREATE TRIGGER reject_delete BEFORE DELETE ON $table $onDelete BEGIN SELECT RAISE(ABORT, 'blocked delete'); END");
      await expectLater(
          shop.reopen(trip.id),
          throwsA(predicate<Object>(
              (e) => e.toString().contains('blocked delete'))));
      expect((await lists.loadLists()).single.isConfirmed, isTrue);
      expect((await ledger.loadAll()).single.id, trip.expenseId);
      await db.customStatement('DROP TRIGGER reject_delete');
      await shop.reopen(trip.id);
      expect((await lists.loadLists()).single.isConfirmed, isFalse);
      expect(await ledger.loadAll(), isEmpty);
    });
  }
}
