import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import 'account_sheet_line.dart';

/// Поле на листе аккаунта: значок на полях, мелкая подпись и строка, на которой
/// пишут. Рамки нет: пишут на бумаге, а не в окошке.
class AccountTextField extends StatefulWidget {
  const AccountTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.mark,
    required this.ink,
    this.style,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.actions = const [],
    this.ruled = false,
  });

  final TextEditingController controller;
  final String label;

  /// Что стоит на полях против строки.
  final Widget mark;

  /// Чернила: цвет этого аккаунта, который читается на бумаге.
  final Color ink;
  final TextStyle? style;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<Widget> actions;

  /// Несколько строк, разлинованных до конца листа.
  final bool ruled;

  @override
  State<AccountTextField> createState() => _AccountTextFieldState();
}

class _AccountTextFieldState extends State<AccountTextField> {
  static const _above = 8.0;
  static const _below = 7.0;
  static const _noteLines = 4;

  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = widget.style ??
        theme.textTheme.bodyLarge!.copyWith(
          color: theme.colorScheme.onSurface,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          height: 1.45,
        );
    final field = TextField(
      controller: widget.controller,
      focusNode: _focus,
      obscureText: widget.obscureText,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      minLines: widget.ruled ? _noteLines : null,
      maxLines: widget.ruled ? null : 1,
      style: style,
      cursorColor: widget.ink,
      decoration: InputDecoration(
        labelText: widget.label,
        labelStyle: theme.textTheme.bodyMedium?.copyWith(
          color: widget.ink,
          fontWeight: FontWeight.w700,
        ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        contentPadding: const EdgeInsets.only(top: _above, bottom: _below),
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
      ),
    );
    final row = Row(
      crossAxisAlignment:
          widget.ruled ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      children: [
        SizedBox(
          width: AccountSheet.margin,
          height: 48,
          child: Center(child: widget.mark),
        ),
        const SizedBox(width: 8),
        Expanded(child: field),
        ...widget.actions,
        const SizedBox(width: AccountSheet.right),
      ],
    );
    if (widget.ruled) return _ruled(style, row);
    return ListenableBuilder(
      listenable: _focus,
      child: row,
      builder: (context, row) => TweenAnimationBuilder<double>(
        tween: Tween(end: _focus.hasFocus ? 1 : 0),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 310),
        curve: Curves.easeOutCubic,
        child: row,
        builder: (context, drawn, row) => CustomPaint(
          foregroundPainter: AccountSheetLine(ink: widget.ink, drawn: drawn),
          child: row,
        ),
      ),
    );
  }

  Widget _ruled(TextStyle style, Widget row) {
    final line =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
    return CustomPaint(
      painter: NotebookPaperLinesPainter(
        color: AppPalette.writingLine,
        top: _labelHeight + line,
        lineHeight: line,
      ),
      // Писать начинают в любом месте разлинованного листа.
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        excludeFromSemantics: true,
        onTap: _focus.requestFocus,
        child: Align(alignment: Alignment.topCenter, child: row),
      ),
    );
  }

  /// Место подписи над первой строкой.
  double get _labelHeight =>
      _above + MediaQuery.textScalerOf(context).scale(14) * 0.75 * 1.45 + 6;
}
