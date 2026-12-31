import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../security/app_cipher.dart';
import 'media_migration.dart';

class MediaStorage {
  static const encryptedExtension = '.ezm';

  /// Каталог вложений. Читается один раз при запуске, потому что превью в
  /// списке нужен путь прямо в `build`, а `getApplicationDocumentsDirectory`
  /// асинхронен.
  static String? _root;

  static Future<String> initialize() async =>
      _root ??= (await getApplicationDocumentsDirectory()).path;

  /// Только для тестов: подменить каталог вложений.
  static set debugRoot(String? value) => _root = value;

  /// Ссылка на вложение → путь на этом устройстве.
  ///
  /// В записи хранится имя файла, а не путь: путь свой у каждого устройства,
  /// и запись, приехавшая с чужого телефона, указывала бы в пустоту. Каталог
  /// подставляется здесь и только здесь.
  ///
  /// [encrypted] — шифруются ли вложения на диске у этого устройства, то есть
  /// задан ли PIN. Флаг здесь не хранится: правда о нём одна и живёт в
  /// состоянии безопасности, сюда её передаёт тот, кто её и так знает.
  static String resolve(String reference, {bool encrypted = false}) {
    if (isExternal(reference)) return reference;
    final root = _root;
    if (root == null) {
      throw StateError('MediaStorage.initialize() has not been awaited');
    }
    final name = referenceFor(reference);
    return p.join(root, encrypted ? '$name$encryptedExtension' : name);
  }

  /// Путь или имя → то, что кладётся в запись: чистое имя без каталога и без
  /// хвоста шифрования.
  ///
  /// Шифрование на диске — дело устройства, и записи о нём знать нечего:
  /// иначе телефон с PIN рассылал бы остальным имена с `.ezm`, а телефон без
  /// PIN искал бы у себя файл, которого так не называл.
  ///
  /// Абсолютные пути и хвост `.ezm` ещё приходят от устройств со сборкой до
  /// 1.1.0. Условие уйдёт, когда обновятся все устройства.
  static String referenceFor(String path) {
    if (isExternal(path)) return path;
    final name = path.split(RegExp(r'[\\/]')).last;
    return name.endsWith(encryptedExtension)
        ? name.substring(0, name.length - encryptedExtension.length)
        : name;
  }

  /// Имена файлов, на которые указывают ссылки, по одному на файл.
  ///
  /// Снимок, оставшийся строкой внутри записи, и адрес в сети — не файлы:
  /// они ездят вместе с записью, и ни облаку, ни копии, ни уборке до них дела
  /// нет.
  static Set<String> storedNames(Iterable<String> references) => {
        for (final reference in references)
          if (!isExternal(reference)) referenceFor(reference),
      };

  /// Ссылка, которую нельзя превратить в файл: снимок, оставшийся строкой
  /// внутри записи (веб), или адрес в сети.
  static bool isExternal(String value) =>
      value.startsWith('data:') ||
      value.startsWith('http') ||
      value.startsWith('blob:');

  /// Кладёт снимок так, как это устройство хранит вложения.
  ///
  /// [atRest] — ключ местного шифрования; без него файл ложится открытым.
  /// Раньше новые вложения всегда ложились открытыми, даже когда PIN задан:
  /// шифровал их только разовый переход при включении PIN, а всё добавленное
  /// после оставалось незащищённым.
  Future<String> saveImage(XFile file, AppCipher? atRest) async {
    final root = await initialize();
    final extension = _safeImageExtension(file.name);
    final name = 'image_${DateTime.now().microsecondsSinceEpoch}$extension';
    if (atRest == null) {
      await file.saveTo(p.join(root, name));
      return name;
    }
    await writePlainBytes(name, await file.readAsBytes(), atRest);
    return name;
  }

  /// Перекладывает только что записанный голос в ту форму, в какой устройство
  /// хранит вложения.
  ///
  /// Запись идёт прямо в файл, и зашифровать её на лету нечем — значит это
  /// делается сразу после остановки.
  Future<void> protectRecording(String reference, AppCipher? atRest) async {
    if (atRest == null) return;
    await initialize();
    final plain = File(resolve(reference));
    if (!await plain.exists()) return;
    await writePlainBytes(reference, await plain.readAsBytes(), atRest);
    await plain.delete();
  }

  Future<String> createVoicePath() async {
    final root = await initialize();
    return p.join(
      root,
      'voice_${DateTime.now().microsecondsSinceEpoch}.m4a',
    );
  }

  /// Файл вложения в том виде, в каком он на этом устройстве лежит.
  ///
  /// Форм две — открытая и зашифрованная, — и какая настоящая, решает не имя
  /// в записи, а состояние устройства. Поэтому ищется та, что есть.
  Future<File?> storedFile(String reference) async {
    if (isExternal(reference)) return null;
    await initialize();
    for (final encrypted in const [false, true]) {
      final file = File(resolve(reference, encrypted: encrypted));
      if (await file.exists()) return file;
    }
    return null;
  }

  Future<bool> exists(String reference) async {
    if (isExternal(reference)) return true;
    return await storedFile(reference) != null;
  }

  /// Открытые байты вложения. [atRest] нужен, только если файл лежит
  /// зашифрованным.
  Future<Uint8List> readPlainBytes(String reference, AppCipher? atRest) async {
    final file = await storedFile(reference);
    if (file == null) {
      throw StateError('Attachment $reference is not on this device');
    }
    final bytes = await file.readAsBytes();
    if (!p.basename(file.path).endsWith(encryptedExtension)) return bytes;
    if (atRest == null) {
      throw StateError('Attachment $reference is encrypted and locked');
    }
    return atRest.decryptBytes(bytes);
  }

  /// Положить пришедшие байты так, как их хранит это устройство.
  ///
  /// Имя не выдумывается заново: оно и есть общая опознавательная метка
  /// вложения, по ней же файл лежит в облаке.
  Future<void> writePlainBytes(
    String reference,
    Uint8List bytes,
    AppCipher? atRest,
  ) async {
    await initialize();
    await File(resolve(reference, encrypted: atRest != null)).writeAsBytes(
      atRest == null ? bytes : await atRest.encryptBytes(bytes),
      flush: true,
    );
  }

  Future<void> deleteOwnedFiles(
    Iterable<String> references, {
    required Set<String> usedPaths,
  }) async {
    if (references.isEmpty) return;
    await initialize();
    final used = usedPaths.map(referenceFor).toSet();
    for (final reference in references.toSet()) {
      final name = referenceFor(reference);
      if (used.contains(name) || !_isOwnedName(name)) continue;
      await _deleteBothForms(name);
    }
  }

  /// Обе формы одного вложения: после смены режима на диске могла остаться
  /// вторая, и оставлять её — значит хранить незашифрованную копию.
  Future<void> _deleteBothForms(String name) async {
    for (final encrypted in const [false, true]) {
      final file = File(resolve(name, encrypted: encrypted));
      if (await file.exists()) await file.delete();
    }
  }

  Future<MediaMigration> stageEncryption(
          Iterable<String> references, AppCipher cipher) =>
      _stage(references, cipher, encrypt: true);

  Future<MediaMigration> stageDecryption(
          Iterable<String> references, AppCipher cipher) =>
      _stage(references, cipher, encrypt: false);

  Future<MediaMigration> _stage(Iterable<String> references, AppCipher cipher,
      {required bool encrypt}) async {
    final staged = MediaMigration();
    final names = storedNames(references);
    if (names.isEmpty) return staged;
    await initialize();
    try {
      for (final name in names) {
        final source = File(resolve(name, encrypted: !encrypt));
        final target = File(resolve(name, encrypted: encrypt));
        if (!await source.exists()) {
          if (encrypt && await target.exists()) {
            // Завершённый перенос можно повторить только с тем же ключом.
            await cipher.decryptBytes(await target.readAsBytes());
          }
          continue;
        }
        final input = await source.readAsBytes();
        final plain = encrypt ? input : await cipher.decryptBytes(input);
        if (!await target.exists()) {
          final output = encrypt ? await cipher.encryptBytes(plain) : plain;
          await target.create(exclusive: true);
          staged.created.add(target.path);
          await target.writeAsBytes(output, flush: true);
        }
        final written = await target.readAsBytes();
        final verified = encrypt ? await cipher.decryptBytes(written) : written;
        if (!listEquals(plain, verified)) {
          throw StateError('Attachment migration conflict');
        }
        staged.targets[source.path] = target.path;
      }
      return staged;
    } on Object {
      await rollbackMigration(staged);
      rethrow;
    }
  }

  Future<void> commitMigration(MediaMigration staged) async {
    staged.committing = true;
    for (final entry in staged.targets.entries) {
      if (!await File(entry.value).exists()) {
        throw StateError('Missing migration target');
      }
      final source = File(entry.key);
      if (await source.exists()) await source.delete();
    }
  }

  Future<void> rollbackMigration(MediaMigration staged) async {
    if (staged.committing) {
      throw StateError('Media migration already committing');
    }
    for (final path in staged.created) {
      final target = File(path);
      if (await target.exists()) await target.delete();
    }
  }

  Future<String> materializeAudio(String reference, AppCipher? atRest) async {
    final file = await storedFile(reference);
    if (file == null) return resolve(reference);
    if (!p.basename(file.path).endsWith(encryptedExtension)) return file.path;
    final cache = await getTemporaryDirectory();
    final destination = p.join(
      cache.path,
      'playing_${DateTime.now().microsecondsSinceEpoch}.m4a',
    );
    await File(destination).writeAsBytes(
      await readPlainBytes(reference, atRest),
      flush: true,
    );
    return destination;
  }

  Future<void> deleteTemporaryAudio(String path) async {
    final file = File(path);
    if (p.basename(path).startsWith('playing_') && await file.exists()) {
      await file.delete();
    }
  }

  bool _isOwnedName(String name) =>
      name.startsWith('image_') || name.startsWith('voice_');

  String _safeImageExtension(String name) {
    final extension = p.extension(name).toLowerCase();
    return switch (extension) {
      '.jpg' || '.jpeg' || '.png' || '.gif' || '.webp' => extension,
      _ => '.jpg',
    };
  }
}
