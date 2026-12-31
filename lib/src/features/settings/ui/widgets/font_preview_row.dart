import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/settings_rows.dart';

/// Строка выбора шрифта записей: имя и образец им набранный.
class FontPreviewRow extends StatelessWidget {
  const FontPreviewRow({
    super.key,
    required this.style,
    required this.selected,
    required this.phrase,
    required this.onTap,
  });

  final AppContentFontStyle style;
  final bool selected;
  final String phrase;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ChoiceRow(
        selected: selected,
        onTap: onTap,
        height: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(style.label, style: Theme.of(context).textTheme.labelMedium),
            Text(
              phrase,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: style.family,
                fontFamilyFallback: const ['Manrope'],
                fontSize: 17,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      );
}
