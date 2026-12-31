import 'dart:convert';

import 'package:drift/native.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_data/ez_data_io.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/backup_test_support.dart';
import '../support/local_storage_test_support.dart';

const _source = SqliteMemoryRepository.legacyStorageKey;
const _done = SqliteMemoryRepository.legacyMigrationKey;

class _InterruptedPreferences extends Fake implements SharedPreferences {
  _InterruptedPreferences(String raw) : disk = {_source: raw};
  final Map<String, Object> disk;
  bool failMark = false;
  bool failRemove = false;
  int writes = 0;
  int removals = 0;

  @override
  bool? getBool(String key) => disk[key] as bool?;
  @override
  String? getString(String key) => disk[key] as String?;
  @override
  bool containsKey(String key) => disk.containsKey(key);
  @override
  Future<void> reload() async {}
  @override
  Future<bool> setBool(String key, bool value) async {
    writes++;
    if (failMark) return false;
    disk[key] = value;
    return true;
  }

  @override
  Future<bool> remove(String key) async {
    removals++;
    if (failRemove) return false;
    disk.remove(key);
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final date = DateTime(2026, 12, 29, 10, 11, 12, 7, 456);
  final before = memoryItem('note', date)
      .copyWith(body: 'Первый текст', imagePaths: const ['photo.jpg']);
  final edited = before.copyWith(body: 'Новая версия после импорта');
  final second = memoryItem('other', date);
  String encode(List<MemoryItem> rows) =>
      jsonEncode([for (final row in rows) row.toJson()]);
  final raw = encode([before]);
  late AppDatabase database;
  late SharedPreferences prefs;
  SqliteMemoryRepository open([SharedPreferences? source]) =>
      SqliteMemoryRepository(
          database: database,
          legacyPreferences: source ?? prefs,
          closeDatabase: false);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
  });

  test('one verified migration for simultaneous readers, with full precision',
      () async {
    final source = _InterruptedPreferences(raw);
    final repo = open(source);
    final reads =
        await Future.wait([repo.loadAll(), repo.loadAll(), repo.loadAll()]);
    for (final rows in reads) {
      expect(rows.single.toJson(), before.toJson());
    }
    expect(source.getString(_source), isNull);
    expect(source.getBool(_done), isTrue);
    expect(source.writes, 1);
    expect(source.removals, 1);
  });

  test('lost flag cannot replace newer SQLite text on retry', () async {
    final source = _InterruptedPreferences(encode([before, second]))
      ..failMark = true;
    await expectLater(open(source).loadAll(), throwsStateError);
    expect(source.getString(_source), isNotNull);
    await open().upsert(edited);
    source.failMark = false;
    final current = {
      for (final row in await open(source).loadAll()) row.id: row
    };
    expect(current['note']!.toJson(), edited.toJson());
    expect(current['other']!.toJson(), second.toJson());
    expect(source.getString(_source), encode([before, second]));
    expect(source.getBool(_done), isTrue);
  });

  test('completed import never resurrects deleted or edited notes', () async {
    await open().upsert(edited);
    final data = encode([before, second]);
    await prefs.setString(_source, data);
    expect((await open().loadAll()).single.toJson(), edited.toJson());
    expect(prefs.getString(_source), data);
    await open().delete(edited.id);
    expect(await open().loadAll(), isEmpty);
    expect(prefs.getString(_source), data);
  });

  test('a verified leftover from an old version is removed on upgrade',
      () async {
    await open().replaceAll([second, before]);
    await prefs.setString(_source, raw);
    expect(await open().loadAll(), hasLength(2));
    expect(prefs.containsKey(_source), isFalse);
  });

  test('failure to remove is retryable and does not commit a duplicate',
      () async {
    final source = _InterruptedPreferences(raw)..failRemove = true;
    final repo = open(source);
    await expectLater(repo.loadAll(), throwsStateError);
    expect(source.getBool(_done), isTrue);
    expect(source.getString(_source), raw);
    source.failRemove = false;
    expect((await repo.loadAll()).single.toJson(), before.toJson());
    expect(source.getString(_source), isNull);
    expect((await open(source).loadAll()).single.toJson(), before.toJson());
  });

  test('a dropped insert rolls back the batch before marking it complete',
      () async {
    await prefs.setString(_source, encode([before, second]));
    await database.customStatement("""
      CREATE TEMP TRIGGER lost_note BEFORE INSERT ON memory_items
      WHEN NEW.id = 'other' BEGIN SELECT RAISE(IGNORE); END
    """);
    final repo = open();
    await expectLater(repo.loadAll(), throwsStateError);
    expect(await database.select(database.memoryItems).get(), isEmpty);
    expect(prefs.getString(_source), encode([before, second]));
    expect(prefs.containsKey(_done), isFalse);
    await database.customStatement('DROP TRIGGER lost_note');
    expect(await repo.loadAll(), hasLength(2));
  });

  test('invalid old JSON after successful migration does not hide SQLite',
      () async {
    await open().upsert(edited);
    await prefs.setString(_source, '{');
    expect((await open().loadAll()).single.toJson(), edited.toJson());
    expect(prefs.getString(_source), '{');
  });

  test('a conflicting old snapshot survives PIN on and off without resurfacing',
      () async {
    final storage = TestLocalStorage(database);
    await storage.memoryRepository
        .upsert(edited.copyWith(imagePaths: const []));
    await prefs.setString(_source, raw);
    final pin = AppCipher.random();
    addTearDown(pin.destroy);
    final migration = SecurityDataMigrationService(storage);
    await migration.encryptPlainData(cipher: pin);
    expect(prefs.containsKey(_source), isFalse);
    expect(
        prefs.getKeys().map(prefs.get).join(), isNot(contains('Первый текст')));
    expect(await open().loadAll(), isEmpty);
    await migration.encryptPlainData(cipher: pin);
    await migration.decryptToPlainData(pin);
    expect(prefs.getString(_source), raw);
    expect((await open().loadAll()).single.body, edited.body);
  });
}
