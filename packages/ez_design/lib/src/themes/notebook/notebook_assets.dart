import 'dart:async';

import 'package:flutter/material.dart';

import '../../components/keycap/keycap_surface.dart';
import '../../components/lens/lens_glass.dart';
import '../../tokens/app_textures.dart';

abstract final class NotebookAssets {
  /// Светлая тема — серебристая кожа и под страницей, и на панелях.
  static const lightPage = AppTextures.silverLeather;
  static const lightLeather = AppTextures.silverLeather;

  /// Сколько точек картинки кожи приходится на один dp. Кожа везде кладётся
  /// плиткой этого размера: растянутая на экран, она шла крупными пятнами.
  static const grain = 3.0;

  /// Зерно бумаги: карточки и дни в обеих темах.
  static const paper = AppTextures.paperGrain;

  /// Тёмная тема — чёрная кожа и под страницей, и на панелях.
  static const darkPaper = AppTextures.blackLeather;
  static const darkLeather = AppTextures.blackLeather;

  /// Decodes only what the first visible frame needs: the leather, the paper,
  /// the sheets pinned to the wall and the shaders of the keys and the lens.
  static Future<void> preloadCurrent({required bool dark}) async {
    await Future.wait([
      _load(AssetImage(dark ? darkLeather : lightLeather)),
      _load(const AssetImage(paper)),
      for (final picture in const [
        ...AppTextures.wideSheets,
        ...AppTextures.squareSheets,
        ...AppTextures.wideShades,
        ...AppTextures.squareShades,
        AppTextures.redPin,
        AppTextures.whitePin,
      ])
        _load(AssetImage(picture)),
      KeycapSurface.shader.load(),
      LensGlass.asset.load(),
    ]).timeout(const Duration(seconds: 2));
  }

  /// Warms theme-picker and alternate-theme textures after the first frame.
  static Future<void> preloadDeferred({required bool currentIsDark}) async {
    await Future.wait([
      _load(AssetImage(currentIsDark ? lightLeather : darkLeather)),
    ]).timeout(const Duration(seconds: 2));
  }

  static Future<void> _load(ImageProvider provider) {
    final completer = Completer<void>();
    final stream = provider.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (_, __) {
        stream.removeListener(listener);
        if (!completer.isCompleted) {
          completer.complete();
        }
      },
      onError: (_, __) {
        stream.removeListener(listener);
        if (!completer.isCompleted) {
          completer.complete();
        }
      },
    );
    stream.addListener(listener);
    return completer.future;
  }
}
