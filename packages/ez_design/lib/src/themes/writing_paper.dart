import 'package:flutter/material.dart';

import '../components/page_motion/hung_sheet.dart';
import '../tokens/app_palette.dart';
import 'paper_sheet.dart';

/// Лист, на котором пишут: бумага своей темы с зерном. Кожа — это обложка, а
/// текст записывают на бумаге. Им же оборачивается листок, снятый со стены.
class WritingPaper extends StatelessWidget {
  const WritingPaper({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SheetLanding(
        child: DecoratedBox(
      decoration: paperDecoration(
        context,
        radius: paperRadius,
        boxShadow: [
          BoxShadow(
            color: AppPalette.black.withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    ));
  }
}
