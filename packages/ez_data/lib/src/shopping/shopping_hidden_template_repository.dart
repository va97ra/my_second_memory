import 'package:ez_domain/ez_domain.dart';

import '../security/encrypted_entity_list_store.dart';
import '../security/encrypted_json_store.dart';
import '../security/secure_entity_backend.dart';
import '../storage/local_entity_list_store.dart';
import 'shopping_hidden_template_format.dart';

abstract interface class ShoppingHiddenTemplateRepository {
  Future<List<ShoppingHiddenTemplate>> loadHidden();

  Future<void> saveHidden(List<ShoppingHiddenTemplate> templates);
}

class LocalShoppingHiddenTemplateRepository
    implements ShoppingHiddenTemplateRepository {
  const LocalShoppingHiddenTemplateRepository();

  static const _store = LocalEntityListStore(shoppingHiddenTemplateFormat);

  @override
  Future<List<ShoppingHiddenTemplate>> loadHidden() => _store.loadAll();

  @override
  Future<void> saveHidden(List<ShoppingHiddenTemplate> templates) =>
      _store.saveAll(templates);
}

class EncryptedShoppingHiddenTemplateRepository
    implements ShoppingHiddenTemplateRepository {
  const EncryptedShoppingHiddenTemplateRepository({
    required this.store,
    this.plainRepository,
    this.backend,
  });

  final EncryptedJsonStore store;
  final ShoppingHiddenTemplateRepository? plainRepository;
  final SecureEntityBackend? backend;

  EncryptedEntityListStore<ShoppingHiddenTemplate> get _list =>
      EncryptedEntityListStore(
        format: shoppingHiddenTemplateFormat,
        store: store,
        loadPlain: plainRepository?.loadHidden,
        savePlain: plainRepository?.saveHidden,
        backend: backend,
      );

  @override
  Future<List<ShoppingHiddenTemplate>> loadHidden() => _list.loadAll();

  @override
  Future<void> saveHidden(List<ShoppingHiddenTemplate> templates) =>
      _list.saveAll(templates);
}
