import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cli_util/cli_util.dart' show sdkPath;
import 'package:path/path.dart' as p;

typedef Json = Map<String, dynamic>;

/// LSP uses byte lengths even for documents containing Cyrillic or emoji.
Stream<Json> readPackets(Stream<List<int>> stream) async* {
  final pending = <int>[];
  int? size;
  await for (final chunk in stream) {
    pending.addAll(chunk);
    while (true) {
      if (size == null) {
        final stop = pending.indexOf(13);
        if (stop < 0 || stop + 3 >= pending.length) {
          if (pending.length > 8192) throw const FormatException('LSP header');
          break;
        }
        var i = stop;
        while (i + 3 < pending.length &&
            !(pending[i] == 13 &&
                pending[i + 1] == 10 &&
                pending[i + 2] == 13 &&
                pending[i + 3] == 10)) {
          i++;
        }
        if (i + 3 >= pending.length) {
          if (pending.length > 8192) throw const FormatException('LSP header');
          break;
        }
        if (i > 8192) throw const FormatException('LSP header');
        final header = ascii.decode(pending.sublist(0, i));
        final length = RegExp(r'^Content-Length:[ \t]*(\d+)[ \t]*\r?$',
                caseSensitive: false, multiLine: true)
            .allMatches(header);
        if (length.length != 1) {
          throw const FormatException('Expected one Content-Length');
        }
        size = int.parse(length.single[1]!);
        if (size > 64 * 1024 * 1024) {
          throw const FormatException('LSP packet too large');
        }
        pending.removeRange(0, i + 4);
      }
      if (pending.length < size) break;
      final data = pending.sublist(0, size);
      pending.removeRange(0, size);
      size = null;
      final message = jsonDecode(utf8.decode(data));
      if (message is! Json) {
        throw const FormatException('Expected an LSP object');
      }
      yield message;
    }
  }
  if (pending.isNotEmpty || size != null) {
    throw const FormatException('Truncated LSP packet');
  }
}

/// The language server invalidated a request while indexing a new edit.
class DocumentChanged implements Exception {
  const DocumentChanged();
  @override
  String toString() => 'Документ изменился во время анализа.';
}

class DartServer {
  DartServer._(this._child, this.onNotification) {
    _subscription = readPackets(_child.stdout).listen(
      (message) {
        try {
          _receive(message);
        } on Object catch (error) {
          _failed(error);
        }
      },
      onError: _failed,
      onDone: () => _failed(StateError('Сервер Dart отключился')),
      cancelOnError: true,
    );
    _errors = _child.stderr.listen(stderr.add);
    unawaited(_child.stdin.done.catchError((Object e) {
      _failed(e);
    }));
  }

  static Future<DartServer> start(void Function(String, Json) notice) async {
    final executable =
        p.join(sdkPath, 'bin', Platform.isWindows ? 'dart.exe' : 'dart');
    final child = await Process.start(executable, const [
      'language-server',
      '--protocol=lsp',
      '--client-id=diary-trace',
    ]);
    return DartServer._(child, notice);
  }

  final Process _child;
  final void Function(String, Json) onNotification;
  final _waiting = <int, Completer<Object?>>{};
  final _disconnected = Completer<Object>();
  Future<Object> get disconnected => _disconnected.future;
  late final StreamSubscription<Json> _subscription;
  late final StreamSubscription<List<int>> _errors;
  int _id = 0;

  void _failed(Object reason) {
    if (!_disconnected.isCompleted) _disconnected.complete(reason);
    for (final reply in _waiting.values) {
      if (!reply.isCompleted) reply.completeError(reason);
    }
    _waiting.clear();
  }

  void _send(Json data) {
    final bytes = utf8.encode(jsonEncode({'jsonrpc': '2.0', ...data}));
    _child.stdin.add(ascii.encode('Content-Length: ${bytes.length}\r\n\r\n'));
    _child.stdin.add(bytes);
  }

  void _receive(Json message) {
    final method = message['method'] as String?;
    final id = message['id'];
    if (method == null) {
      final reply = _waiting[id];
      if (reply == null || reply.isCompleted) return;
      if (!message.containsKey('error') && !message.containsKey('result')) {
        throw const FormatException('Missing LSP result');
      }
      final error = message['error'] as Json?;
      if (error == null) {
        reply.complete(message['result']);
      } else if (error['code'] == -32801) {
        reply.completeError(const DocumentChanged());
      } else {
        reply.completeError(StateError('${error["code"]} ${error["message"]}'));
      }
    } else if (id != null) {
      if (method == 'window/workDoneProgress/create') {
        _send({'id': id, 'result': null});
      } else {
        _send({
          'id': id,
          'error': {'code': -32601, 'message': method}
        });
      }
    } else {
      onNotification(method, message['params'] as Json? ?? {});
    }
  }

  Future<Object?> request(String method, [Json? params]) async {
    if (_disconnected.isCompleted) throw await disconnected;
    final id = ++_id;
    final reply = _waiting[id] = Completer<Object?>();
    try {
      _send({'id': id, 'method': method, if (params != null) 'params': params});
      return await reply.future
          .timeout(Duration(seconds: method == 'shutdown' ? 3 : 90));
    } finally {
      _waiting.remove(id);
    }
  }

  void notify(String method, [Json? params]) =>
      _send({'method': method, if (params != null) 'params': params});

  Future<void> close() async {
    try {
      if (!_disconnected.isCompleted) {
        await request('shutdown');
        notify('exit');
        await _child.stdin.close().timeout(const Duration(seconds: 2));
      }
      await _child.exitCode.timeout(const Duration(seconds: 4));
    } on Object {
      _child.kill();
      await _child.exitCode.timeout(const Duration(seconds: 4));
    } finally {
      await _subscription.cancel();
      await _errors.cancel();
    }
  }
}
