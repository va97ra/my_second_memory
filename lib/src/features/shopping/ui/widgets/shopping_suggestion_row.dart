import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Строка подсказки под полем: высотой в палец, с мягким нажатием.
class ShoppingSuggestionRow extends StatelessWidget {
  const ShoppingSuggestionRow({
    super.key,
    required this.icon,
    required this.text,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String text;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return NotebookPressable(
      onTap: onTap,
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            const SizedBox(width: 12),
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
