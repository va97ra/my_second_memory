import 'dart:io';

import 'package:path/path.dart' as p;

import 'trace_server.dart';

Json startOf(Json item, [String field = 'range']) =>
    (item[field] as Json)['start'] as Json;

bool covers(Json range, Json point) {
  int compare(Json a, Json b) {
    final line = (a['line'] as int).compareTo(b['line'] as int);
    return line != 0
        ? line
        : (a['character'] as int).compareTo(b['character'] as int);
  }

  return compare(range['start'] as Json, point) <= 0 &&
      compare(range['end'] as Json, point) > 0;
}

List<Json> maps(Object? value) => (value as List?)?.cast<Json>() ?? const [];

/// LSP offsets are zero-based UTF-16. Terminal links start at one.
String location(String path, Json point) =>
    '${p.relative(path)}:${(point["line"] as int) + 1}:${(point["character"] as int) + 1}';

Json? enclosing(List<Json> symbols, Json point) {
  for (final symbol in symbols) {
    if (!covers(symbol['range'] as Json, point)) continue;
    final inner = enclosing(maps(symbol['children']), point);
    if (inner != null) return inner;
    // Method, constructor, function. A field declaration is not a call.
    if (const {6, 9, 12}.contains(symbol['kind'])) return symbol;
  }
  return null;
}

typedef Request = Future<Object?> Function(String method, Json params);

class CallTree {
  CallTree(this.request, this.write, this.depth);
  final Request request;
  final void Function(String) write;
  final int depth;
  final _expanded = <String>{};
  int _budget = 24;

  Future<void> show(String path, Json symbol) async {
    final at = startOf(symbol, 'selectionRange');
    write('  ${symbol["name"]}  ${location(path, at)}');
    if (depth == 0) return;
    final roots = maps(await request('textDocument/prepareCallHierarchy', {
      'textDocument': {'uri': File(path).absolute.uri.toString()},
      'position': at,
    }));
    if (roots.isEmpty) {
      write('  Сервер не построил иерархию для этого символа.');
      return;
    }
    final root = roots.first;
    _expanded.add(_key(root));
    await _walk(root, 1, {_key(root)});
  }

  String _key(Json item) {
    final at = startOf(item, 'selectionRange');
    return '${item["uri"]}#${at["line"]}:${at["character"]}';
  }

  Future<void> _walk(Json target, int level, Set<String> branch) async {
    final callers =
        maps(await request('callHierarchy/incomingCalls', {'item': target}));
    var found = false;
    final indent = '  ' * level;
    for (final caller in callers) {
      final item = caller['from'] as Json;
      final uri = Uri.parse(item['uri'] as String);
      if (uri.scheme != 'file' ||
          !p.isWithin(Directory.current.path, uri.toFilePath())) {
        continue;
      }
      found = true;
      final key = _key(item);
      final repeated = !_expanded.add(key);
      final refs = maps(caller['fromRanges']);
      final at = refs.isEmpty
          ? startOf(item, 'selectionRange')
          : refs.first['start'] as Json;
      final extra = refs.length > 1 ? ' (ещё ${refs.length - 1})' : '';
      final suffix = branch.contains(key)
          ? ' (цикл)'
          : repeated
              ? ' (уже показано)'
              : '';
      write(
          '$indent← ${item["name"]}  ${location(uri.toFilePath(), at)}$extra$suffix');
      if (--_budget == 0) {
        write('  Предел в 24 вызова. Продолжите от нужной строки через --at.');
        return;
      }
      if (!repeated && level < depth) {
        await _walk(item, level + 1, {...branch, key});
        if (_budget == 0) return;
      }
    }
    if (!found && level == 1) write('  Прямые вызовы в проекте не найдены.');
  }
}
