import 'package:flutter/material.dart';

class ShoppingItemFieldLabel extends StatelessWidget {
  const ShoppingItemFieldLabel(this.label, {super.key, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final caption = Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(label, style: Theme.of(context).textTheme.labelMedium),
    );
    if (onTap == null) return caption;
    return ExcludeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: caption,
      ),
    );
  }
}
