import 'package:flutter/material.dart';

/// Поле, привязанное к значению закупки.
///
/// Пока человек набирает, поле его не перебивает. Значение, пришедшее извне —
/// с другого устройства или после правки в другом месте, — встаёт в поле,
/// только когда в нём нет курсора.
class ShoppingBoundField extends StatefulWidget {
  const ShoppingBoundField({
    super.key,
    required this.value,
    required this.onChanged,
    this.decoration = const InputDecoration(),
    this.style,
    this.keyboardType,
    this.textAlign = TextAlign.start,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final InputDecoration decoration;
  final TextStyle? style;
  final TextInputType? keyboardType;
  final TextAlign textAlign;

  @override
  State<ShoppingBoundField> createState() => _ShoppingBoundFieldState();
}

class _ShoppingBoundFieldState extends State<ShoppingBoundField> {
  late final _controller = TextEditingController(text: widget.value);
  final _focus = FocusNode();

  @override
  void didUpdateWidget(ShoppingBoundField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focus.hasFocus && widget.value != _controller.text) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      focusNode: _focus,
      onChanged: widget.onChanged,
      decoration: widget.decoration,
      style: widget.style,
      keyboardType: widget.keyboardType,
      textAlign: widget.textAlign,
    );
  }
}
