import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Что можно сделать с закупкой целиком: переименовать и удалить.
class ShoppingEditorMenu extends StatelessWidget {
  const ShoppingEditorMenu({
    super.key,
    required this.onRename,
    required this.onDelete,
  });

  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return PopupMenuButton<VoidCallback>(
      key: const ValueKey('shopping_menu'),
      tooltip: strings.shoppingRename,
      style: notebookIconButtonStyle(),
      icon: const Icon(Icons.more_vert_rounded, size: 22),
      onSelected: (action) => action(),
      itemBuilder: (context) => [
        PopupMenuItem(
          key: const ValueKey('shopping_rename'),
          value: onRename,
          child: Text(strings.shoppingRename),
        ),
        PopupMenuItem(
          key: const ValueKey('shopping_delete'),
          value: onDelete,
          child: Text(strings.delete),
        ),
      ],
    );
  }
}
