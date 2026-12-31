import 'package:ez_domain/ez_domain.dart';

import '../finance/finance_repository.dart';
import '../security/secure_entity_backend.dart';
import 'encrypted_shopping_list_repository.dart';
import 'shopping_list_repository.dart';

/// Две части одной покупки. Вызывается в общей очереди записи дневника.
/// С PIN обе таблицы находятся в одной базе. Без PIN список в настройках,
/// а журнал в SQLite. В браузере оба хранилища записывают по одному ключу.
class ShoppingCheckout {
  const ShoppingCheckout({
    required this.lists,
    required this.before,
    required this.after,
    required this.database,
    this.expense,
    this.removeId,
  });

  final ShoppingListRepository lists;
  final List<ShoppingList> before;
  final List<ShoppingList> after;
  final SecureEntityBackend? database;
  final FinanceEntry? expense;
  final String? removeId;

  Future<List<FinanceEntry>> save(
    FinanceRepository ledger,
    List<FinanceEntry> entries,
    Future<void> Function(String, DateTime) markDeleted,
  ) async {
    final next = [
      for (final row in entries)
        if (row.id != expense?.id && row.id != removeId) row,
      if (expense case final entry?) entry,
    ];
    final db = database;
    final sharedTransaction = db != null &&
        lists is EncryptedShoppingListRepository &&
        identical((lists as EncryptedShoppingListRepository).backend, db);
    var written = false;
    Future<void> write() async {
      await lists.saveLists(after);
      written = true;
      // При объединении с отдельным чеком нельзя оставить две суммы.
      // У хранилища без транзакций журнал заменяется за одно действие.
      if (db == null && expense != null && removeId != null) {
        await markDeleted(removeId!, DateTime.now());
        await ledger.replaceAll(next);
        return;
      }
      if (expense case final entry?) await ledger.upsertAll([entry]);
      if (removeId case final id?) {
        await markDeleted(id, DateTime.now());
        await ledger.deleteAll([id]);
      }
    }

    try {
      if (db != null) {
        await db.transaction(write);
      } else {
        await write();
      }
    } catch (_) {
      // Если список записан за пределами SQLite, возвращаем его только
      // при подтверждённой первой записи. Контроллеры перечитают оба файла.
      if (written && !sharedTransaction) await lists.saveLists(before);
      rethrow;
    }
    return next;
  }
}
