import 'package:flutter/material.dart';

import 'shopping_field_line.dart';
import 'shopping_item_field_label.dart';

/// Поле, привязанное к значению закупки.
///
/// Пока человек набирает, поле его не перебивает. Значение, пришедшее извне —
/// с другого устройства или после правки в другом месте, — встаёт в поле,
/// только когда в нём нет курсора.
class ShoppingBoundField extends StatefulWidget {
  const ShoppingBoundField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.hintText,
    this.suffixText,
    this.style,
    this.keyboardType,
    this.validate,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final String hintText;
  final String? suffixText;
  final TextStyle? style;
  final TextInputType? keyboardType;
  final String? Function(String)? validate;

  @override
  State<ShoppingBoundField> createState() => _ShoppingBoundFieldState();
}

class _ShoppingBoundFieldState extends State<ShoppingBoundField> {
  late final _controller = TextEditingController(text: widget.value);
  final _focus = FocusNode();

  @override
  void didUpdateWidget(ShoppingBoundField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_focus.hasFocus || widget.value == _controller.text) return;
    // TextFormField сообщает об изменении родительской форме.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _focus.hasFocus || widget.value == _controller.text) {
        return;
      }
      _controller.text = widget.value;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final validate = widget.validate;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ShoppingItemFieldLabel(widget.label, onTap: _focus.requestFocus),
        Semantics(
          label: widget.label,
          child: TextFormField(
            controller: _controller,
            focusNode: _focus,
            autovalidateMode: AutovalidateMode.always,
            validator: (text) => validate?.call(text ?? ''),
            onChanged: (text) {
              if (validate?.call(text) == null) widget.onChanged(text);
            },
            decoration: shoppingFieldLine(context).copyWith(
              hintText: widget.hintText,
              suffixText: widget.suffixText,
            ),
            style: widget.style,
            keyboardType: widget.keyboardType,
          ),
        ),
      ],
    );
  }
}
