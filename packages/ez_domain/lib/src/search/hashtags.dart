/// В каталоге сохраняется исходное написание, сравнение идёт по одному ключу.
String foldSearchText(String value) => value.toLowerCase().replaceAll('ё', 'е');

abstract final class Hashtags {
  // Дефис допустим внутри имени. Фрагменты URL, C# и удвоенная решётка
  // не создают тег. Без lookbehind для совместимости с браузерами.
  static const _word = r'[\p{L}\p{N}_][\p{L}\p{N}\p{M}_]*';
  static const _name = '$_word(?:-$_word)*';
  static final _token = RegExp(
    r'(^|[^\p{L}\p{M}\p{N}_#/=])#(' '$_name)',
    unicode: true,
  );
  static final _whole = RegExp('^#?($_name)' r'$', unicode: true);
  static final _tail = RegExp(r'(?:^|\s)(#\S*)$', unicode: true);

  /// При выборе подсказки сохраняем уже введённые слова и другие теги.
  static String? lastFragment(String query) =>
      _tail.firstMatch(query)?.group(1);

  static String complete(String query, String tag) {
    final fragment = lastFragment(query);
    if (fragment == null) return '#$tag';
    return '${query.substring(0, query.length - fragment.length)}#$tag';
  }

  static String normalize(String name) {
    final trimmed = name.trim();
    return foldSearchText(
        trimmed.startsWith('#') ? trimmed.substring(1) : trimmed);
  }

  /// У старых записей список меток мог храниться отдельно и без решётки.
  static String? nameOf(String value) =>
      _whole.firstMatch(value.trim())?.group(1);

  static Iterable<({String name, int start, int end})> tokens(
      String text) sync* {
    for (final match in _token.allMatches(text)) {
      final name = match[2]!;
      yield (name: name, start: match.end - name.length - 1, end: match.end);
    }
  }

  static Set<String> inText(String text) =>
      {for (final token in tokens(text)) normalize(token.name)};
}
