import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../tool/src/trace_calls.dart';
import '../../tool/src/trace_report.dart';
import '../../tool/src/trace_server.dart';
import '../../tool/src/trace_stack.dart';
import '../../tool/trace.dart' as cli;

Json _at(int line, [int column = 0]) => {'line': line, 'character': column};
Json _range(int start, int end) => {'start': _at(start), 'end': _at(end)};
Json _symbol(String name, int line, {int? end, int kind = 12}) => {
      'uri': File('tool/trace.dart').absolute.uri.toString(),
      'name': name,
      'kind': kind,
      'range': _range(line, end ?? line + 1),
      'selectionRange': _range(line, line + 1),
    };

List<int> _packet(Json data) {
  final bytes = utf8.encode(jsonEncode(data));
  return [
    ...ascii.encode(
        'content-type: application/json\r\ncontent-length: ${bytes.length}\r\n\r\n'),
    ...bytes,
  ];
}

void main() {
  group('LSP transport', () {
    test('byte lengths, optional headers, split UTF-8 and adjacent frames',
        () async {
      final first = <String, dynamic>{'id': 1, 'result': 'Проверка 🕰️'};
      final second = <String, dynamic>{'id': 2, 'result': null};
      final bytes = [..._packet(first), ..._packet(second)];
      for (final chunks in [
        [bytes],
        bytes.map((b) => [b]).toList()
      ]) {
        expect(await readPackets(Stream.fromIterable(chunks)).toList(),
            [first, second]);
      }
    });
    test('never accepts incomplete, ambiguous or oversized packets', () async {
      for (final broken in [
        'abc',
        'X-Other: 2\r\n\r\n{}',
        'Content-Length: 2\r\ncontent-length: 3\r\n\r\n{}',
        'Content-Length: 8\r\n\r\n{}',
        'Content-Length: 67108865\r\n\r\n',
        'Content-Length: 2\r\n\r\n[]',
        'Content-Length: 1\r\n\r\n{',
        'x' * 8193,
        '${'x' * 8193}\r\nContent-Length: 2\r\n\r\n{}',
      ]) {
        await expectLater(
            readPackets(Stream.value(utf8.encode(broken))).toList(),
            throwsFormatException,
            reason: broken.substring(0, broken.length.clamp(0, 24)));
      }
    });
    test('server capabilities can be booleans or options', () {
      expect(providerAvailable(true), isTrue);
      expect(providerAvailable(<String, dynamic>{}), isTrue);
      expect(providerAvailable(false), isFalse);
      expect(providerAvailable(null), isFalse);
    });
    test(
        'only completion of the active Dart analysis cycle unblocks a clean result',
        () async {
      final cycle = AnalysisCycle();
      void status(String kind, [String token = 'ANALYZING']) => cycle.receive({
            'token': token,
            'value': {'kind': kind}
          });
      status('begin');
      var finished = false;
      final idle = cycle.idle.then((_) => finished = true);
      status('begin');
      status('end', 'unrelated');
      await Future<void>.delayed(Duration.zero);
      expect(finished, isFalse);
      status('end');
      await idle;
      expect(finished, isTrue);
      status('end');
      await cycle.idle;
    });
  });

  test('restarts an invalidated request and waits for delayed diagnostics',
      () async {
    final path = File('tool/trace.dart').absolute.path;
    final report = TraceReport([path], 0, null);
    final server = _EditingServer(report);
    report.server = server;
    final result = await report.run(false, Completer<void>().future);
    expect(server.attempts, 2);
    expect(result, 1);
  });

  group('finding callers', () {
    test('selects innermost callable, end exclusive, columns start at one', () {
      final outer = _symbol('Editor', 0, end: 8, kind: 5);
      final method = _symbol('save', 1, end: 7, kind: 6);
      final nested = _symbol('commit', 2, end: 4);
      outer['children'] = [method];
      method['children'] = [nested];
      expect(enclosing([outer], _at(2)), same(nested));
      expect(enclosing([outer], _at(4)), same(method));
      expect(enclosing([outer], _at(7)), isNull);
      expect(enclosing([outer], _at(8)), isNull);
      expect(location('tool/trace.dart', _at(2, 4)), endsWith(':3:5'));
    });
    test('recursion stops, shared callers and multiple sites are labelled',
        () async {
      final a = _symbol('save', 10);
      final b = _symbol('click', 4);
      final outside = _symbol('external', 0)
        ..['uri'] =
            Directory.current.parent.uri.resolve('other.dart').toString();
      var count = 0;
      Future<Object?> request(String method, Json params) async {
        count++;
        if (method == 'textDocument/prepareCallHierarchy') return [a];
        expect(method, 'callHierarchy/incomingCalls');
        final item = params['item'] as Json;
        if (item['name'] == 'save') {
          return [
            {'from': outside},
            {
              'from': b,
              'fromRanges': [_range(5, 6), _range(6, 7)]
            },
            {'from': b},
          ];
        }
        return [
          {'from': a}
        ];
      }

      final lines = <String>[];
      await CallTree(request, lines.add, 8).show('tool/trace.dart', a);
      final output = lines.join('\n');
      expect(count, 3);
      expect(output, contains('trace.dart:6:1 (ещё 1)'));
      expect(output, contains('цикл'));
      expect(output, contains('уже показано'));
      expect(output, isNot(contains('external')));
    });
    test('limits a wide graph and makes no requests at depth zero', () async {
      final root = _symbol('root', 0);
      var requests = 0;
      Future<Object?> request(String method, Json params) async {
        requests++;
        if (method == 'textDocument/prepareCallHierarchy') return [root];
        return [
          for (var i = 1; i <= 40; i++) {'from': _symbol('caller$i', i)}
        ];
      }

      final lines = <String>[];
      await CallTree(request, lines.add, 0).show('tool/trace.dart', root);
      expect(requests, 0);
      await CallTree(request, lines.add, 1).show('tool/trace.dart', root);
      expect(lines.where((line) => line.contains('←')), hasLength(24));
      expect(requests, 2);
      expect(lines.last, contains('--at'));
    });
  });

  test('stacks show local packages and tests only, omitting log content', () {
    final packages = localPackages();
    expect(packages.keys, containsAll(['ezhednevnik_v2', 'ez_domain']));
    expect(packages, isNot(contains('flutter')));
    final testFile = File('test/tool/trace_test.dart').absolute.uri;
    final rows = projectFrames([
      'exception: value from a private field',
      '#0   save (package:ezhednevnik_v2/main.dart:43:8)',
      '#1   handle (package:flutter/src/gestures/events.dart:13:1)',
      '#2   callee (package:ez_domain/ez_domain.dart:25:1)',
      '#3   notLocal (../other.dart:42:2)',
      '#4   test ($testFile:11:2)',
      '#5   fail (package:no_such_package/x.dart:1:4)',
    ], packages)
        .toList();
    expect(rows, hasLength(3));
    expect(rows.first, '#0 save  ${p.join('lib', 'main.dart')}:43:8');
    expect(rows[1], startsWith('#2 callee'));
    expect(rows.last, endsWith('trace_test.dart:11:2'));
    expect(rows.join(), isNot(contains('private')));
  });

  test('usage mistakes fail before starting the server', () async {
    for (final args in <List<String>>[
      [],
      ['--depth=-1', 'lib/main.dart'],
      ['--depth=9', 'lib/main.dart'],
      ['--at=0:1', 'lib/main.dart'],
      ['--at=1:1', 'lib/main.dart', 'tool/trace.dart'],
      ['--stack', 'x', '--watch'],
      ['pubspec.yaml'],
      ['missing-trace-source.dart'],
    ]) {
      await expectLater(
          cli.run(cli.parser.parse(args)), throwsA(isA<cli.UsageError>()));
    }
  });
  test('stack mode reports whether there are application frames', () async {
    final dir = await Directory.systemTemp.createTemp('diary-trace-test-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File(p.join(dir.path, 'test.log'));
    Future<int> run() => cli.run(cli.parser.parse(['--stack', file.path]));
    await file.writeAsString('ordinary log\n');
    expect(await run(), 1);
    await file.writeAsString(
        '#1   execute (package:ezhednevnik_v2/main.dart:5:11)\n');
    expect(await run(), 0);
  });
}

class _EditingServer extends Fake implements DartServer {
  _EditingServer(this.report);

  final TraceReport report;
  int attempts = 0;

  @override
  void notify(String method, [Json? params]) {
    expect(method, 'textDocument/didOpen');
  }

  @override
  Future<Object?> request(String method, [Json? params]) async {
    if (method == 'textDocument/documentSymbol') {
      if (++attempts == 1) throw const DocumentChanged();
      return <Json>[];
    }
    expect(method, 'textDocument/hover');
    void progress(String kind) => report.receive(r'$/progress', {
          'token': 'ANALYZING',
          'value': {'kind': kind},
        });
    progress('begin');
    Timer.run(() {
      void diagnostics(int version, List<Json> values) =>
          report.receive('textDocument/publishDiagnostics', {
            'uri': File(report.paths.single).uri.toString(),
            'diagnostics': values,
            'version': version,
          });
      diagnostics(1, [
        {'range': _range(0, 1), 'message': 'test issue', 'severity': 1}
      ]);
      diagnostics(0, []);
      progress('end');
    });
    return null;
  }
}
