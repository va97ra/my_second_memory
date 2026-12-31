import '../memory/memory_item.dart';
import '../memory/memory_title.dart';
import '../memory/styled_text.dart';
import 'hashtags.dart';

/// Неизменяемая текстовая проекция. При вводе следующей буквы заново
/// разбирать разметку, имена тегов и регистр всех записей не нужно.
class SearchText {
  SearchText(this.title, this.detail)
      : folded = foldSearchText('$title\n$detail');

  factory SearchText.memory(MemoryItem item) {
    final body = item.plainBody.trim();
    final title = StyledText.plainOf(item.title).trim();
    final useBody = title.isEmpty || isDerivedMemoryTitle(title, body);
    final details = [
      if (!useBody && body.isNotEmpty) body,
      if (item.paymentCategory case final category?) category,
      for (final tag in item.tags)
        if (Hashtags.nameOf(tag) case final name?) '#$name' else tag,
    ];
    return SearchText(useBody ? body : title, details.join('\n'));
  }

  final String title;
  final String detail;
  final String folded;

  /// По одному имени на запись, в том числе при совпадении заголовка с текстом.
  late final Map<String, String> tags = _extractTags();

  Map<String, String> _extractTags() {
    if (!folded.contains('#')) return const {};
    final names = <String, String>{};
    for (final token in Hashtags.tokens('$title\n$detail')) {
      names.putIfAbsent(Hashtags.normalize(token.name), () => token.name);
    }
    return Map.unmodifiable(names);
  }
}
