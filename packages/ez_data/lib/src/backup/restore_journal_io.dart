import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'restore_journal.dart';

/// На телефоне и ПК без PIN часть разделов в SQLite, часть в настройках.
/// Файл в закрытом каталоге приложения публикуется целиком, до первой записи.
/// Под PIN все разделы уже охвачены единой транзакцией SQLite.
class FileRestoreJournal extends RestoreJournal {
  const FileRestoreJournal({this.directory});

  final Directory? directory;

  Future<File> _file() async {
    final dir = directory ?? await getApplicationSupportDirectory();
    return File(p.join(dir.path, 'ezhednevnik_v2.restore'));
  }

  @override
  Future<String?> read() async {
    final file = await _file();
    if (await file.exists()) return file.readAsString();
    // Обрыв до переименования не затронул дневник.
    final pending = File('${file.path}.part');
    if (await pending.exists()) await pending.delete();
    return null;
  }

  @override
  Future<void> create(String value) async {
    final file = await _file();
    final pending = File('${file.path}.part');
    await pending.create(exclusive: true);
    try {
      await pending.writeAsString(value, flush: true);
      if (await file.exists()) throw StateError('Restore already started');
      await pending.rename(file.path);
    } finally {
      if (await pending.exists()) await pending.delete();
    }
  }

  @override
  Future<void> remove() async {
    await (await _file()).delete();
  }
}
