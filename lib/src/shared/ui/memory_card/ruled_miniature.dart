import 'dart:math' as math;

import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import 'record_page_text.dart';

/// Страница редактора в миниатюре: те же буквы на тех же линейках, но мельче.
///
/// Чем больше написано, тем мельче копия, чтобы весь текст поместился на листке.
/// Мельче предела она не становится: лучше разборчивое начало с многоточием.
class RuledMiniature extends StatelessWidget {
  const RuledMiniature({super.key, required this.text, this.ink});

  /// Текст страницы, набранный её стилем.
  final TextSpan Function(TextStyle page) text;
  final Color? ink;

  /// Во сколько раз копия меньше страницы: берётся первая, где поместилось всё.
  static const _scales = [0.76, 0.68, 0.6, 0.54, 0.48];

  /// А если не поместилось ни в одной, начало пишется так.
  static const _legible = 0.62;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final page = recordPageStyle(context).copyWith(color: ink);
    final line = AppContentTypography.of(context)
        .measuredLineHeight(page, scaler: scaler);
    final words = text(page);
    return LayoutBuilder(
      builder: (context, box) {
        final room = box.biggest;
        if (room.isEmpty) return const SizedBox.shrink();
        final scale = math.min(
          _scaleFor(words, room, scaler),
          // Одна строка видна целиком и на самом низком листке.
          room.height / line,
        );
        final sheet = room / scale;
        return FittedBox(
          fit: BoxFit.fill,
          child: SizedBox.fromSize(
            size: sheet,
            child: CustomPaint(
              painter: NotebookPaperLinesPainter(
                color: AppPalette.writingLine,
                top: line,
                lineHeight: line,
              ),
              child: Text.rich(
                words,
                maxLines: math.max(1, (sheet.height / line + 0.02).floor()),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        );
      },
    );
  }

  static double _scaleFor(TextSpan words, Size room, TextScaler scaler) {
    final painter = TextPainter(
      text: words,
      textScaler: scaler,
      textDirection: TextDirection.ltr,
    );
    bool fits(double scale) {
      painter.layout(maxWidth: room.width / scale);
      return painter.height * scale <= room.height;
    }

    try {
      // Самую мелкую пробуют первой: длинный текст не перебирает все размеры на
      // каждом кадре, пока лист растягивают.
      return fits(_scales.last) ? _scales.firstWhere(fits) : _legible;
    } finally {
      painter.dispose();
    }
  }
}
