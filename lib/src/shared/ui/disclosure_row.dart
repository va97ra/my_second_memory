import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Строка, которая раскрывает карточку вниз и сворачивает её обратно.
class DisclosureRow extends StatelessWidget {
  const DisclosureRow({
    required this.label,
    required this.open,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = SectionScope.of(context)
        .inkOn(context, AppSurfacePalette.of(context).panelSurface);
    return Semantics(
      expanded: open,
      child: NotebookPressable(
        keyboard: true,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelLarge?.copyWith(color: color),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                color: color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
