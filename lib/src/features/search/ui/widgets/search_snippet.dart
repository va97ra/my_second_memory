import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

/// Показывает место совпадения даже в длинном комментарии.
class SearchSnippet extends StatelessWidget {
  const SearchSnippet(
      {super.key, required this.text, required this.query, this.title = false});

  final String text;
  final MemorySearch query;
  final bool title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final excerpt = query.excerpt(text);
    final spans = <InlineSpan>[];
    var offset = 0;
    for (final range in query.highlights(excerpt)) {
      if (offset < range.start) {
        spans.add(TextSpan(text: excerpt.substring(offset, range.start)));
      }
      spans.add(TextSpan(
        text: excerpt.substring(range.start, range.end),
        style: TextStyle(
          backgroundColor: colors.primary.withValues(alpha: 0.20),
          color: colors.onSurface,
          fontWeight: FontWeight.w800,
        ),
      ));
      offset = range.end;
    }
    if (offset < excerpt.length) {
      spans.add(TextSpan(text: excerpt.substring(offset)));
    }
    return Text.rich(
      TextSpan(children: spans),
      maxLines: title ? 2 : 3,
      overflow: TextOverflow.ellipsis,
      style: title
          ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)
          : theme.textTheme.bodyMedium
              ?.copyWith(color: colors.onSurfaceVariant),
    );
  }
}
