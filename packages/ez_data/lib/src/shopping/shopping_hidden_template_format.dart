import 'package:ez_domain/ez_domain.dart';

import '../storage/entity_list_format.dart';

/// Как лежат отметки об убранных заготовках.
const shoppingHiddenTemplateFormat = EntityListFormat<ShoppingHiddenTemplate>(
  plainKey: 'shopping_hidden_templates_v1',
  encryptedKey: 'encrypted_shopping_hidden_templates_v1',
  entityKind: 'shopping_hidden_template',
  idOf: _idOf,
  toJson: _toJson,
  fromJson: ShoppingHiddenTemplate.fromJson,
);

String _idOf(ShoppingHiddenTemplate template) => template.id;

Map<String, Object?> _toJson(ShoppingHiddenTemplate template) =>
    template.toJson();
