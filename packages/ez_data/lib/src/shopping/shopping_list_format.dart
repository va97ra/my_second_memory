import 'package:ez_domain/ez_domain.dart';

import '../storage/entity_list_format.dart';

/// Как закупки лежат на устройстве.
const shoppingListFormat = EntityListFormat<ShoppingList>(
  plainKey: 'shopping_lists_v1',
  encryptedKey: 'encrypted_shopping_lists_v1',
  entityKind: 'shopping_list',
  idOf: _idOf,
  toJson: _toJson,
  fromJson: ShoppingList.fromJson,
);

String _idOf(ShoppingList list) => list.id;

Map<String, Object?> _toJson(ShoppingList list) => list.toJson();
