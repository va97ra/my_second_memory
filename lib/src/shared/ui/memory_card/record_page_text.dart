import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

/// Буквы на странице записи: ими пишут в редакторе, ими же написана её
/// миниатюра на листке дня.
TextStyle recordPageStyle(BuildContext context) {
  final theme = Theme.of(context);
  return AppContentTypography.of(context).apply(
    theme.textTheme.bodyLarge?.copyWith(
      color: theme.colorScheme.onSurface,
      fontSize: 17,
      fontWeight: FontWeight.w600,
      height: 1.5,
    ),
    manropeWeight: FontWeight.w600,
  );
}

/// Что написано на листке: своё название и текст.
///
/// Название обычно и есть начало текста, и показывать его дважды незачем:
/// тогда [title] пустой. Но бывает и своё: у дня рождения это имя, а текста
/// может не быть вовсе.
({String title, StyledText body}) recordWords(MemoryItem item) {
  final body = StyledText.parse(item.body.trim());
  final title = item.title.trim();
  final repeats =
      body.plain.startsWith(title.replaceFirst(RegExp(r'\.\.\.$'), ''));
  return (title: repeats ? '' : title, body: body);
}
