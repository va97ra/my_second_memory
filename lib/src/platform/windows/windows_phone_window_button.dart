import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Кнопка окна в строке часов: неяркая, пока к ней не подвели мышь.
class WindowsPhoneWindowButton extends StatefulWidget {
  const WindowsPhoneWindowButton({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  State<WindowsPhoneWindowButton> createState() =>
      _WindowsPhoneWindowButtonState();
}

class _WindowsPhoneWindowButtonState extends State<WindowsPhoneWindowButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return Semantics(
      label: widget.label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: NotebookPressable(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(22),
          // Нажимается вся клетка, подсвечивается кружок внутри неё.
          child: Container(
            width: 44,
            height: 44,
            padding: const EdgeInsets.all(5),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ink.withValues(alpha: _hovered ? 0.16 : 0),
              ),
              child: Icon(
                widget.icon,
                size: 20,
                color: ink.withValues(alpha: _hovered ? 1 : 0.72),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
