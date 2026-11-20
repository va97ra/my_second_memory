import 'package:ez_domain/ez_domain.dart';

abstract interface class ShoppingListRepository {
  Future<List<ShoppingList>> loadLists();

  Future<void> saveLists(List<ShoppingList> lists);
}
