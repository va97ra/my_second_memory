import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/keycap_picker_sheet.dart';

/// Выбор размера; null — выбор отменили.
Future<({TextSize? size})?> pickTextSize(
    BuildContext context, TextSize? current) {
  final strings = AppStrings.of(context);
  final options = <(TextSize?, String)>[
    (TextSize.small, strings.formatSmall),
    (null, strings.formatNormal),
    (TextSize.large, strings.formatLarge),
    (TextSize.huge, strings.formatHuge),
  ];
  return showKeycapMenu(
    context,
    options: [
      for (final (size, label) in options)
        KeycapOption(
          (size: size),
          label,
          style: TextStyle(fontSize: 16 * (size?.scale ?? 1)),
          lit: size == current,
          key: ValueKey('format_size_${size?.name ?? 'normal'}'),
        ),
    ],
  );
}

/// Выбор шрифта — из того же списка, что и шрифт записей в настройках;
/// null — выбор отменили, `font: null` — шрифт записи.
Future<({AppContentFontStyle? font})?> pickTextFont(
  BuildContext context,
  String? current,
) {
  final strings = AppStrings.of(context);
  return showKeycapMenu(
    context,
    options: [
      KeycapOption(
        (font: null),
        strings.formatDefault,
        lit: current == null,
        key: const ValueKey('format_font_default'),
      ),
      for (final font in AppContentFontStyle.values)
        KeycapOption(
          (font: font),
          font.label,
          detail: 'Съешь ещё этих мягких французских булок',
          style: TextStyle(fontFamily: font.family, fontSize: 18),
          lit: font.name == current,
          key: ValueKey('format_font_${font.name}'),
        ),
    ],
  );
}
