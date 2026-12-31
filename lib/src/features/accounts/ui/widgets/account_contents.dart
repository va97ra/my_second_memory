import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'account_field_icons.dart';

/// Что лежит в аккаунте — значками заполненных полей, без самих значений.
class AccountContents extends StatelessWidget {
  const AccountContents({super.key, required this.account});

  static const _iconSize = 16.0;

  final AccountItem account;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final fields = [
      if (account.login.isNotEmpty) (AccountFieldIcons.login, strings.login),
      if (account.email.isNotEmpty) (AccountFieldIcons.email, strings.email),
      if (account.password.isNotEmpty)
        (AccountFieldIcons.password, strings.password),
      if (account.website.isNotEmpty)
        (AccountFieldIcons.website, strings.website),
      if (account.note.isNotEmpty) (AccountFieldIcons.note, strings.note),
    ];

    return Semantics(
      label: [for (final (_, name) in fields) name].join(', '),
      child: Row(
        spacing: 9,
        children: [
          for (final (icon, _) in fields)
            Icon(
              icon,
              size: _iconSize,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
        ],
      ),
    );
  }
}
