import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../themes/notebook/notebook_assets.dart';
import '../../themes/paper_sheet.dart';

/// Изнанка листа: бумага с зерном, сквозь которую едва видна лицевая сторона.
class PagePaperBack {
  const PagePaperBack({required this.paper, required this.grain});

  factory PagePaperBack.of(BuildContext context) => PagePaperBack(
        paper: paperColorOf(context),
        grain: paperGrainOf(context),
      );

  static const textureAsset = NotebookAssets.paper;

  /// Насколько просвечивает лицо.
  static const _ghost = 0.1;

  final Color paper;
  final double grain;

  ui.Image compose(ui.Image front, ui.Image? texture, double ratio) {
    final area =
        Offset.zero & Size(front.width.toDouble(), front.height.toDouble());
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..drawColor(paper, BlendMode.src);
    if (texture != null) {
      final shader = ui.ImageShader(
        texture,
        TileMode.repeated,
        TileMode.repeated,
        Matrix4.diagonal3Values(
          ratio / NotebookAssets.grain,
          ratio / NotebookAssets.grain,
          1,
        ).storage,
      );
      canvas.drawRect(
        area,
        Paint()
          ..shader = shader
          ..color = Colors.black.withValues(alpha: grain),
      );
    }
    canvas.drawImage(
      front,
      Offset.zero,
      Paint()..color = Colors.black.withValues(alpha: _ghost),
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(front.width, front.height);
    picture.dispose();
    return image;
  }
}
