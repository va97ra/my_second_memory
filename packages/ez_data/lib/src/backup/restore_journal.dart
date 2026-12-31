import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../security/app_cipher.dart';
import '../storage/checked_preferences.dart';
import '../storage/diary_repositories.dart';
import 'backup_restore_data.dart';

/// До замены нескольких независимых хранилищ сохраняем прежние разделы.
/// Вложений здесь нет: импорт никогда не заменяет существующие файлы.
/// При аварийном выходе журнал читается до открытия дневника и синхронизации.
abstract class RestoreJournal {
  const RestoreJournal();

  Future<String?> read();
  Future<void> create(String value);
  Future<void> remove();

  Future<void> begin(BackupRestoreData previous, AppCipher? cipher) async {
    if (await read() != null) {
      throw StateError('A restore still needs recovery');
    }
    final json = jsonEncode(previous.toPayload());
    final content = cipher == null ? json : await cipher.encryptString(json);
    final checksum = await Sha256().hash(utf8.encode(content));
    final value = '1.${base64Encode(checksum.bytes)}.$content';
    // Потеря точности при сериализации не должна обнаружиться только
    // на следующем запуске, когда прежних строк уже нет.
    final decoded = await _decode(value, cipher);
    if (!decoded.hasSameRecords(previous)) {
      throw StateError('Restore journal cannot preserve these records');
    }
    await create(value);
    if (await read() != value) throw StateError('Journal write failed');
  }

  Future<BackupRestoreData> _decode(String value, AppCipher? cipher) async {
    final separator = value.indexOf('.', 2);
    if (!value.startsWith('1.') || separator < 3) {
      throw const FormatException('Invalid restore journal');
    }
    final content = value.substring(separator + 1);
    final actual = await Sha256().hash(utf8.encode(content));
    if (base64Encode(actual.bytes) != value.substring(2, separator)) {
      throw const FormatException('Incomplete restore journal');
    }
    final json = cipher == null ? content : await cipher.decryptString(content);
    final payload = jsonDecode(json) as Map<String, dynamic>;
    if (!payload.keys
        .toSet()
        .containsAll(BackupRestoreData.empty.toPayload().keys)) {
      throw const FormatException('Incomplete restore snapshot');
    }
    return BackupRestoreData.fromPayload(payload, media: const []);
  }

  /// При повторной попытке источник остаётся неизменным до полной сверки.
  Future<bool> recover(
      DiaryRepositories Function() open, AppCipher? cipher) async {
    final saved = await read();
    if (saved == null) return false;
    final previous = await _decode(saved, cipher);
    await open().writeVerified(previous, rollback: true);
    await finish();
    return true;
  }

  Future<void> finish() async {
    try {
      await remove();
    } on Object {
      if (await read() != null) rethrow;
      return;
    }
    if (await read() != null) throw StateError('Restore journal still present');
  }
}

/// В браузере отказ квоты при создании журнала предшествует первой правке.
/// Под PIN весь снимок зашифрован ключом дневника.
class PreferencesRestoreJournal extends RestoreJournal {
  const PreferencesRestoreJournal();

  static const _key = 'diary_restore_journal_v1';

  @override
  Future<String?> read() async =>
      (await SharedPreferences.getInstance()).getString(_key);

  @override
  Future<void> create(String value) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.containsKey(_key)) throw StateError('Restore already started');
    await prefs.saveDiaryString(_key, value);
  }

  @override
  Future<void> remove() async =>
      (await SharedPreferences.getInstance()).removeDiaryValue(_key);
}
