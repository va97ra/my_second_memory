import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import 'field_clear_button.dart';

/// Полоса шапки со строкой поиска. Стоит на месте периода: найденное не
/// делится на страницы, листать нечего, и полоса отдана запросу.
class RecordSearchField extends StatefulWidget {
  const RecordSearchField({
    super.key,
    required this.query,
    required this.hint,
    required this.onChanged,
  });

  /// Значение меняется и с клавиатуры, и по нажатию на тег.
  final String query;

  /// Где ищут — подсказка в пустой строке.
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  State<RecordSearchField> createState() => _RecordSearchFieldState();
}

class _RecordSearchFieldState extends State<RecordSearchField> {
  final _focus = FocusNode();
  late final TextEditingController _controller =
      TextEditingController(text: widget.query);

  @override
  void didUpdateWidget(RecordSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_controller.text == widget.query) return;
    _controller.value = TextEditingValue(
      text: widget.query,
      selection: TextSelection.collapsed(offset: widget.query.length),
    );
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    _focus.requestFocus();
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final style = theme.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w800,
      height: 1.08,
    );

    return Row(
      children: [
        Expanded(
          child: TextField(
            key: const ValueKey('feed_search_field'),
            controller: _controller,
            focusNode: _focus,
            // Строку открыли затем, чтобы набрать запрос. Уже набранный
            // запрос клавиатуру не поднимает: человек смотрит найденное.
            autofocus: widget.query.isEmpty,
            textInputAction: TextInputAction.search,
            textAlignVertical: TextAlignVertical.center,
            maxLines: 1,
            style: style,
            onChanged: widget.onChanged,
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: style?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
              isDense: true,
              constraints:
                  const BoxConstraints(minHeight: notebookIconButtonSize),
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
            ),
          ),
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _controller,
          builder: (context, value, _) => value.text.isEmpty
              ? const SizedBox.shrink()
              : FieldClearButton(
                  key: const ValueKey('feed_search_clear'),
                  tooltip: strings.clearSearch,
                  onPressed: _clear,
                ),
        ),
      ],
    );
  }
}
