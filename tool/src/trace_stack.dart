import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Only project frames. External dependencies and unrelated log lines are
/// omitted, including the values and exception messages printed by a test.
Iterable<String> projectFrames(
    Iterable<String> lines, Map<String, String> packages) sync* {
  final frame = RegExp(r'^\s*(#\d+)\s+(.+?)\s+\((.+\.dart):(\d+):(\d+)\)');
  final ansi = RegExp(r'\x1b\[[0-9;]*m');
  for (final line in lines) {
    final parts = frame.firstMatch(line.replaceAll(ansi, ''));
    if (parts == null) continue;
    final path = parts[3]!;
    final uri = Uri.tryParse(path);
    String source;
    if (uri != null && uri.scheme == 'package') {
      if (uri.pathSegments.length < 2) continue;
      final root = packages[uri.pathSegments.first];
      if (root == null) continue;
      source = p.joinAll([root, ...uri.pathSegments.skip(1)]);
    } else if (uri != null && uri.scheme == 'file') {
      source = uri.toFilePath();
    } else {
      source = path;
    }
    source = p.normalize(p.absolute(source));
    if (!p.isWithin(Directory.current.path, source)) continue;
    yield '${parts[1]} ${parts[2]}  ${p.relative(source)}:${parts[4]}:${parts[5]}';
  }
}

Map<String, String> localPackages() {
  final config = File('.dart_tool/package_config.json');
  final decoded = jsonDecode(config.readAsStringSync()) as Map<String, dynamic>;
  final entries = (decoded['packages'] as List).cast<Map<String, dynamic>>();
  final result = <String, String>{};
  for (final entry in entries) {
    final root = entry['rootUri'] as String;
    final lib = config.absolute.uri
        .resolve(root.endsWith('/') ? root : '$root/')
        .resolve(entry['packageUri'] as String? ?? 'lib/')
        .toFilePath();
    if (p.isWithin(Directory.current.path, lib)) {
      result[entry['name'] as String] = lib;
    }
  }
  return result;
}
