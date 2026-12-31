import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../themes/notebook/page_ground.dart';

/// Снимок содержимого страницы под [boundary]: пиксель в пиксель, иначе буквы
/// мылятся и страница дёргается ещё до начала движения.
///
/// Прозрачный: кожа и свет под страницей в него не попадают. `null` — снять
/// нечего, страница ещё ни разу не нарисована.
ui.Image? snapshotOf(GlobalKey boundary) {
  final box = boundary.currentContext?.findRenderObject();
  if (box is! RenderRepaintBoundary || box.size.isEmpty) return null;
  if (kDebugMode && box.debugNeedsPaint) return null;
  return box.toImageSync(
    pixelRatio: MediaQuery.devicePixelRatioOf(boundary.currentContext!),
  );
}

/// Кусок кожи со светом, лежащий под [boundary].
ui.Image? groundUnder(GlobalKey boundary) {
  final context = boundary.currentContext;
  final box = context?.findRenderObject();
  if (context == null || box is! RenderBox) return null;
  final ground = PageGround.maybeOf(context);
  final image = ground == null ? null : snapshotOf(ground);
  if (image == null) return null;
  final groundBox = ground!.currentContext!.findRenderObject()! as RenderBox;
  final ratio = MediaQuery.devicePixelRatioOf(context);
  final offset = groundBox.globalToLocal(box.localToGlobal(Offset.zero));
  final width = (box.size.width * ratio).ceil();
  final height = (box.size.height * ratio).ceil();
  if (offset == Offset.zero && image.width == width && image.height == height) {
    return image;
  }
  final piece = _draw(width, height, (canvas) {
    canvas.drawImage(image, -offset * ratio, Paint());
  });
  image.dispose();
  return piece;
}

/// Снимок страницы вместе с кожей под ней: непрозрачный лист.
ui.Image? sheetOf(GlobalKey boundary, {required Color fallback}) {
  final content = snapshotOf(boundary);
  if (content == null) return null;
  final ground = groundUnder(boundary);
  final sheet = _draw(content.width, content.height, (canvas) {
    canvas.drawColor(fallback, BlendMode.src);
    if (ground != null) canvas.drawImage(ground, Offset.zero, Paint());
    canvas.drawImage(content, Offset.zero, Paint());
  });
  content.dispose();
  ground?.dispose();
  return sheet;
}

ui.Image _draw(int width, int height, void Function(Canvas canvas) paint) {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = picture.toImageSync(width, height);
  picture.dispose();
  return image;
}
