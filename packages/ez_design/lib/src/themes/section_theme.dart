import 'package:flutter/material.dart';

import '../components/keycap/keycap_style.dart';
import '../tokens/readable_ink.dart';
import 'app_section.dart';
import 'surface_palette.dart';

/// Открытый раздел: говорит страницам, какой он, и даёт свой цвет главным
/// кнопкам, галочкам, кнопкам-словам и полю, в котором пишут. Странице красить
/// их самой незачем.
class SectionTheme extends StatefulWidget {
  const SectionTheme({
    required this.section,
    required this.child,
    super.key,
  });

  final AppSection section;
  final Widget child;

  @override
  State<SectionTheme> createState() => _SectionThemeState();
}

class _SectionThemeState extends State<SectionTheme> {
  /// Собирается только при смене темы или раздела: стиль кнопки сравнить
  /// нельзя, и новая тема на каждой сборке перестраивала бы все страницы.
  late ThemeData _theme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _theme = _build();
  }

  @override
  void didUpdateWidget(SectionTheme oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.section != widget.section) _theme = _build();
  }

  ThemeData _build() {
    final base = Theme.of(context);
    final color = widget.section.color(context);
    final ink = widget.section
        .inkOn(context, AppSurfacePalette.of(context).panelSurface);
    final focused = base.inputDecorationTheme.focusedBorder;
    return base.copyWith(
      checkboxTheme: base.checkboxTheme.copyWith(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) &&
                  !states.contains(WidgetState.disabled)
              ? color
              : null,
        ),
        checkColor: WidgetStatePropertyAll(readableInkOn(color)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: ink)
            .merge(base.textButtonTheme.style),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        focusedBorder: focused?.copyWith(
          borderSide: focused.borderSide.copyWith(color: ink),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: keycapInColor(
          base.filledButtonTheme.style,
          color,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SectionScope(
        section: widget.section,
        child: Theme(data: _theme, child: widget.child),
      );
}
