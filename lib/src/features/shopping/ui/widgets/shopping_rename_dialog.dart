import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';

/// Название закупки. Пустое — значит «Покупки».
class ShoppingRenameDialog extends StatefulWidget {
  const ShoppingRenameDialog({super.key, required this.title});

  final String title;

  @override
  State<ShoppingRenameDialog> createState() => _ShoppingRenameDialogState();
}

class _ShoppingRenameDialogState extends State<ShoppingRenameDialog> {
  late final _controller = TextEditingController(text: widget.title);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return AlertDialog(
      title: Text(strings.shoppingRename),
      content: TextField(
        key: const ValueKey('shopping_title'),
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(hintText: strings.shoppingTitleHint),
        onSubmitted: (text) => Navigator.pop(context, text),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(strings.save),
        ),
      ],
    );
  }
}
