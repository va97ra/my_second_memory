import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'service_avatar.dart';

/// Верх карточки: буква сервиса, рядом название или полоска выбора цвета.
class AccountCardHeader extends StatelessWidget {
  const AccountCardHeader({
    super.key,
    required this.account,
    required this.accent,
    required this.picker,
    required this.onAvatarTap,
  });

  final AccountItem account;
  final Color accent;
  final Widget? picker;
  final VoidCallback onAvatarTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 6,
      children: [
        Tooltip(
          message: AppStrings.of(context).accountColor,
          child: NotebookPressable(
            key: ValueKey('account_color_${account.id}'),
            onTap: onAvatarTap,
            borderRadius: BorderRadius.circular(8),
            child: SizedBox.square(
              dimension: notebookIconButtonSize,
              child: Center(
                child: ServiceAvatar(name: account.serviceName, color: accent),
              ),
            ),
          ),
        ),
        Expanded(child: picker ?? _name(context)),
      ],
    );
  }

  Widget _name(BuildContext context) {
    final theme = Theme.of(context);
    final site = account.siteName;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          account.serviceName,
          // Без адреса сайта длинному названию достаётся и его строка.
          maxLines: site == null ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w800,
            height: 1.25,
          ),
        ),
        if (site != null)
          Text(
            site,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.3,
            ),
          ),
      ],
    );
  }
}
