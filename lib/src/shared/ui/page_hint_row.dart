import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/app_hints_provider.dart';
import 'page_hint_button.dart';

/// Подсказка страницы в одном ряду с её первым элементом: у инструментов без
/// шапки отдельная строка ради одной кнопки отнимала бы место.
class PageHintRow extends ConsumerWidget {
  const PageHintRow({required this.hint, required this.child, super.key});

  final String hint;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(
        spacing: 8,
        children: [
          if (ref.watch(appHintsProvider)) PageHintButton(hint: hint),
          Expanded(child: child),
        ],
      );
}
