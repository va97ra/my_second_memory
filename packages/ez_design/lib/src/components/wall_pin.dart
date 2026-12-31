import 'package:flutter/material.dart';

import '../tokens/app_textures.dart';

/// Канцелярская булавка, которой листок приколот к стене: снимок вместе с её
/// тенью. Снята в Blender сценой `tool/textures/pinned_sheet.py`.
class WallPin extends StatelessWidget {
  const WallPin({required this.sheet, this.lean = 0, super.key});

  /// Сторона снимка. Остриё — ровно в середине.
  static const size = 40.0;

  /// Цвет листка под булавкой. Красная видна на любом, кроме красного: там
  /// она белая.
  final Color sheet;

  /// Насколько она наклонена иначе, чем на снимке, радианы: руками одинаково
  /// не втыкают.
  final double lean;

  @override
  Widget build(BuildContext context) {
    final hue = HSVColor.fromColor(sheet);
    final reddish = hue.saturation > 0.35 && (hue.hue < 24 || hue.hue > 318);
    return IgnorePointer(
      child: Transform.rotate(
        angle: lean,
        child: Image.asset(
          reddish ? AppTextures.whitePin : AppTextures.redPin,
          width: size,
          height: size,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
