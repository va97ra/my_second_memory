import 'package:ez_domain/ez_domain.dart';

import '../security/encrypted_entity_list_store.dart';
import '../security/encrypted_json_store.dart';
import '../security/secure_entity_backend.dart';
import 'shopping_list_format.dart';
import 'shopping_list_repository.dart';

class EncryptedShoppingListRepository implements ShoppingListRepository {
  const EncryptedShoppingListRepository({
    required this.store,
    this.plainRepository,
    this.backend,
  });

  static final storageKey = shoppingListFormat.encryptedKey;
  static final entityKind = shoppingListFormat.entityKind;

  final EncryptedJsonStore store;
  final ShoppingListRepository? plainRepository;
  final SecureEntityBackend? backend;

  EncryptedEntityListStore<ShoppingList> get _list => EncryptedEntityListStore(
        format: shoppingListFormat,
        store: store,
        loadPlain: plainRepository?.loadLists,
        savePlain: plainRepository?.saveLists,
        backend: backend,
      );

  @override
  Future<List<ShoppingList>> loadLists() => _list.loadAll();

  @override
  Future<void> saveLists(List<ShoppingList> lists) => _list.saveAll(lists);
}
