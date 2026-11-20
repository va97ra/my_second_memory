import 'package:ez_domain/ez_domain.dart';

import '../storage/local_entity_list_store.dart';
import 'shopping_list_format.dart';
import 'shopping_list_repository.dart';

class LocalShoppingListRepository implements ShoppingListRepository {
  const LocalShoppingListRepository();

  static const _store = LocalEntityListStore(shoppingListFormat);

  @override
  Future<List<ShoppingList>> loadLists() => _store.loadAll();

  @override
  Future<void> saveLists(List<ShoppingList> lists) => _store.saveAll(lists);
}
