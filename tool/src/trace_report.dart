import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'trace_calls.dart';
import 'trace_server.dart';

bool providerAvailable(Object? value) => value == true || value is Json;

/// Push diagnostics have no "clean file" response on the first open.
/// Use the Dart server's analysis cycle for files without a fresh publication.
class AnalysisCycle {
  Completer<void>? _running;
  Future<void> get idle => _running?.future ?? Future.value();

  void receive(Json params) {
    if (params['token'] != 'ANALYZING') return;
    final kind = (params['value'] as Json?)?['kind'];
    if (kind == 'begin') _running ??= Completer<void>();
    if (kind == 'end') {
      _running?.complete();
      _running = null;
    }
  }
}

class TraceReport {
  TraceReport(this.paths, this.depth, this.point);
  final List<String> paths;
  final int depth;
  final Json? point;
  late final DartServer server;
  int _revision = 0;
  final _analysis = AnalysisCycle();
  final _published = <String>{};
  bool _hierarchy = false;
  final _diagnostics = <String, List<Json>>{};
  final _contents = <String, String>{};
  final _versions = <String, int>{};
  final _rendered = <String, String>{};

  void receive(String method, Json params) {
    if (method == r'$/progress') _analysis.receive(params);
    if (method != 'textDocument/publishDiagnostics') return;
    final uri = Uri.parse(params['uri'] as String);
    if (uri.scheme != 'file') return;
    final file = uri.toFilePath();
    for (final path in paths) {
      if (!p.equals(file, path)) continue;
      if (params['version'] != null && params['version'] != _versions[path]) {
        return;
      }
      _published.add(path);
      final next = maps(params['diagnostics']);
      if (jsonEncode(_diagnostics[path] ?? const []) == jsonEncode(next)) {
        return;
      }
      _diagnostics[path] = next;
      _revision++;
      break;
    }
  }

  Future<void> init() async {
    final init = await server.request('initialize', {
      'processId': pid,
      'rootUri': Directory.current.uri.toString(),
      'capabilities': {
        'window': {'workDoneProgress': true},
        'textDocument': {
          'publishDiagnostics': {'versionSupport': true},
          'documentSymbol': {'hierarchicalDocumentSymbolSupport': true},
          'callHierarchy': {'dynamicRegistration': false},
        },
      },
      'initializationOptions': {'onlyAnalyzeProjectsWithOpenFiles': true},
    }) as Json;
    final caps = init['capabilities'] as Json;
    _hierarchy = providerAvailable(caps['callHierarchyProvider']);
    if (!providerAvailable(caps['hoverProvider'])) {
      throw UnsupportedError('Сервер не поддерживает hover');
    }
    if (!providerAvailable(caps['documentSymbolProvider'])) {
      throw UnsupportedError('Сервер не поддерживает documentSymbol');
    }
    if (!_hierarchy && depth > 0) {
      stderr.writeln('Иерархия недоступна в этой версии SDK.');
    }
    server.notify('initialized', {});
  }

  Future<bool> _reload() async {
    var changed = false;
    for (final path in paths) {
      final file = File(path);
      final text = await file.readAsString();
      if (_contents[path] == text) continue;
      changed = true;
      _published.remove(path);
      final version = (_versions[path] ?? 0) + 1;
      final doc = {'uri': file.uri.toString(), 'version': version};
      if (_contents.containsKey(path)) {
        server.notify('textDocument/didChange', {
          'textDocument': doc,
          'contentChanges': [
            {'text': text}
          ],
        });
      } else {
        server.notify('textDocument/didOpen', {
          'textDocument': {...doc, 'languageId': 'dart', 'text': text},
        });
      }
      _versions[path] = version;
      _contents[path] = text;
      if (point != null) _rendered.remove(path);
    }
    return changed;
  }

  // The symbol request parses the file. Hover also requests type resolution.
  Future<List<Json>> _resolve(String path) async {
    final doc = {'uri': File(path).uri.toString()};
    final found = maps(await server
        .request('textDocument/documentSymbol', {'textDocument': doc}));
    await server.request('textDocument/hover', {
      'textDocument': doc,
      'position': {'line': 0, 'character': 0},
    });
    return found;
  }

  Future<int> run(bool watch, Future<void> stop) async {
    var handled = -1;
    var invalidations = 0;
    var stopped = false;
    unawaited(stop.then((_) {
      stopped = true;
    }));
    var status = 0;
    do {
      final changed = await _reload();
      if (changed || handled != _revision) {
        if (changed) invalidations = 0;
        try {
          final symbols = <String, List<Json>>{};
          for (final path in paths) {
            symbols[path] = await _resolve(path);
          }
          if (_published.length != paths.length) {
            await Future.any([_analysis.idle, stop])
                .timeout(const Duration(seconds: 90));
          }
          if (stopped) break;
          final version = _revision;
          status = 0;
          final reports = <String, String>{};
          for (final path in paths) {
            final result = await _describe(path, symbols[path]!);
            if (result.failed) status = 1;
            reports[path] = result.text;
          }
          final pending = await _reloadPending();
          if (version == _revision && !pending && !stopped) {
            for (final report in reports.entries) {
              if (_rendered[report.key] == report.value) continue;
              stdout.writeln(report.value);
              _rendered[report.key] = report.value;
            }
            invalidations = 0;
            handled = version;
            if (!watch) return status;
          } else if (!watch && pending) {
            throw StateError(
                'Файл или результаты изменились во время проверки. Повторите запуск.');
          }
        } on DocumentChanged {
          // Invalidate the entire call tree. Never join two source revisions.
          if (++invalidations > 3) rethrow;
          handled = -1;
        }
      }
      await Future<void>.delayed(const Duration(milliseconds: 280));
    } while (!stopped);
    return status;
  }

  Future<bool> _reloadPending() async {
    for (final path in paths) {
      if (await File(path).readAsString() != _contents[path]) return true;
    }
    return false;
  }

  Future<({bool failed, String text})> _describe(
      String path, List<Json> symbols) async {
    final out = StringBuffer();
    var failed = false;
    final entries = _diagnostics[path] ?? const <Json>[];
    final targets = <String, Json>{};
    for (final diagnostic in entries) {
      final at = startOf(diagnostic);
      final severity = diagnostic['severity'] as int? ?? 1;
      final label = const {
            1: 'ОШИБКА',
            2: 'ВНИМАНИЕ',
            3: 'совет',
            4: 'подсказка'
          }[severity] ??
          'замечание';
      if (severity <= 2) failed = true;
      final tag = stdout.hasTerminal &&
              stdout.supportsAnsiEscapes &&
              !Platform.environment.containsKey('NO_COLOR')
          ? '\x1B[${severity == 1 ? 31 : 33}m$label\x1B[0m'
          : label;
      out.writeln('$tag ${location(path, at)}  ${diagnostic["code"] ?? ""}');
      out.writeln('  ${(diagnostic["message"] as String).split("\n").first}');
      final symbol = enclosing(symbols, at);
      if (symbol != null && severity <= 2) {
        targets[jsonEncode(symbol['selectionRange'])] = symbol;
      }
    }
    if (entries.isEmpty) out.writeln('${p.relative(path)} — замечаний нет');
    if (point != null) {
      final symbol = enclosing(symbols, point!);
      if (symbol == null) {
        out.writeln(
            '${location(path, point!)} — функция в этой позиции не найдена.');
        failed = true;
      } else {
        targets[jsonEncode(symbol['selectionRange'])] = symbol;
      }
    }
    if (targets.isNotEmpty) out.writeln('Статические вызовы (← кто вызывает)');
    for (final target in targets.values.take(6)) {
      await CallTree(server.request, out.writeln, _hierarchy ? depth : 0)
          .show(path, target);
    }
    if (targets.length > 6) {
      out.writeln('Показаны первые 6 функций. Остальные доступны через --at.');
    }
    return (failed: failed, text: out.toString().trimRight());
  }
}
