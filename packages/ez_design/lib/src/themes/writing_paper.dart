import 'package:flutter/material.dart';

import '../tokens/app_palette.dart';
import '../tokens/app_textures.dart';
import 'paper_sheet.dart';

/// Лист, на котором пишут: бумага своей темы с зерном. Кожа — это обложка, а
/// текст записывают на бумаге.
class WritingPaper extends StatelessWidget {
  const WritingPaper({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PaperSheet(
      child: DecoratedBox(
        decoration: paperDecoration(
          context,
          asset: AppTextures.writingSheet,
          radius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: AppPalette.black.withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}
