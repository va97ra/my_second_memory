import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Ограничиваем и чтение ранее записанного журнала.
class JournalStorage {
  JournalStorage(this.directory, this.fileName);
  final String? directory;
  final String fileName;

  Future<File> _file() async => File(p.join(
      directory ?? (await getApplicationSupportDirectory()).path, fileName));

  Future<String> read(int maxBytes) async {
    final file = await _file();
    if (!await file.exists()) return '';
    final handle = await file.open();
    try {
      final size = await handle.length();
      if (size > maxBytes) await handle.setPosition(size - maxBytes);
      return utf8.decode(await handle.read(size < maxBytes ? size : maxBytes),
          allowMalformed: true);
    } finally {
      await handle.close();
    }
  }

  Future<void> write(String text, {required bool append}) async {
    final file = await _file();
    if (append) {
      await file.writeAsString(text, mode: FileMode.append, flush: true);
      return;
    }
    final temp = File('${file.path}.next');
    await temp.writeAsString(text, flush: true);
    await temp.rename(file.path);
  }
}
