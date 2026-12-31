import 'package:meta/meta.dart';

import '../memory/memory_item.dart';
import '../search/hashtags.dart';
import '../search/search_text.dart';

/// Строка поиска страницы: открыта ли и что в ней набрано. Одна на ленту и
/// записки.
@immutable
class MemorySearchBar {
  const MemorySearchBar({this.isOpen = false, this.query = ''});

  final bool isOpen;

  /// Что ищут. Живёт только при открытой строке.
  final String query;

  /// Ищет ли страница прямо сейчас: пустая строка ничего не ищет, и под ней
  /// обычное содержимое — иначе прошлые находки казались бы новыми.
  bool get hasQuery => isOpen && query.trim().isNotEmpty;

  /// Каждый вход начинается с пустой строки: прошлый запрос, всплывший сам,
  /// выглядел бы как правка.
  MemorySearchBar toggled() => MemorySearchBar(isOpen: !isOpen);

  MemorySearchBar withQuery(String value) =>
      isOpen ? MemorySearchBar(isOpen: true, query: value) : this;
}

/// Поиск записи по словам.
///
/// Запись найдена, если в её заголовке или тексте встречается каждое слово
/// запроса — в любом порядке и как часть слова: «счетчик ленина» находит
/// «Замена счётчика, ул. Ленина». Регистр и разница между «ё» и «е» не
/// учитываются: человек набирает так, как удобно, а не так, как записал.
class MemorySearch {
  MemorySearch(String query) {
    for (final term in query.trim().split(RegExp(r'\s+'))) {
      if (term.isEmpty) continue;
      if (term.startsWith('#') && Hashtags.nameOf(term) != null) {
        _tags.add(Hashtags.normalize(term));
      } else {
        _words.add(foldSearchText(term));
      }
    }
  }

  final Set<String> _words = {};
  final Set<String> _tags = {};

  /// Пустой запрос ничего не отсеивает.
  bool get isEmpty => _words.isEmpty && _tags.isEmpty;
  bool get hasTags => _tags.isNotEmpty;

  bool matches(MemoryItem item) =>
      isEmpty || matchesText(SearchText.memory(item));

  bool matchesText(SearchText text) =>
      _words.every(text.folded.contains) && _tags.every(text.tags.containsKey);

  /// Ищем первое вхождение без построения всех интервалов длинной записи.
  int _firstMatch(String text) {
    var first = text.length;
    if (_words.isNotEmpty) {
      final folded = foldSearchText(text);
      for (final word in _words) {
        final start = folded.indexOf(word);
        if (start >= 0 && start < first) first = start;
      }
    }
    if (hasTags) {
      for (final token in Hashtags.tokens(text)) {
        if (token.start >= first) break;
        if (_tags.contains(Hashtags.normalize(token.name))) return token.start;
      }
    }
    return first == text.length ? 0 : first;
  }

  /// Ограничиваем и начало, и конец. В виджете остаётся только короткий
  /// текст, даже если исходная запись занимает много страниц.
  String excerpt(String text) {
    final line = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (line.length <= 48) return line;
    final first = _firstMatch(line);
    var start = first < 18 ? 0 : first - 10;
    if (start > 0) {
      if ((line.codeUnitAt(start) & 0xfc00) == 0xdc00) start--;
      final space = line.indexOf(' ', start);
      if (space >= 0 && space < first - 3) start = space + 1;
    }
    var end = start + 150;
    if (end >= line.length) end = line.length;
    if (end < line.length && (line.codeUnitAt(end) & 0xfc00) == 0xdc00) end--;
    return '${start == 0 ? '' : '…'}${line.substring(start, end)}${end == line.length ? '' : '…'}';
  }

  /// Непересекающиеся фрагменты для подсветки в исходном тексте.
  Iterable<({int start, int end})> highlights(String text) sync* {
    if (isEmpty) return;
    final folded = foldSearchText(text);
    final ranges = [
      for (final word in _words)
        for (final match in word.allMatches(folded))
          (start: match.start, end: match.end),
      if (hasTags)
        for (final token in Hashtags.tokens(text))
          if (_tags.contains(Hashtags.normalize(token.name)))
            (start: token.start, end: token.end),
    ]..sort((a, b) => a.start.compareTo(b.start));
    if (ranges.isEmpty) return;
    var current = ranges.first;
    for (final next in ranges.skip(1)) {
      if (current.end < next.start) {
        yield current;
        current = next;
      } else if (next.end > current.end) {
        current = (start: current.start, end: next.end);
      }
    }
    yield current;
  }
}
