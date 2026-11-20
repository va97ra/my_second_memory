import 'package:ez_domain/ez_domain.dart';

import '../storage/entity_list_format.dart';

/// Как аккаунты лежат на устройстве.
const accountListFormat = EntityListFormat<AccountItem>(
  plainKey: 'accounts_v1',
  encryptedKey: 'encrypted_accounts_v1',
  entityKind: 'account',
  idOf: _idOf,
  toJson: _toJson,
  fromJson: AccountItem.fromJson,
);

String _idOf(AccountItem account) => account.id;

Map<String, Object?> _toJson(AccountItem account) => account.toJson();
