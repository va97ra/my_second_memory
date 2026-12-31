import 'dart:convert';

import 'package:ez_domain/ez_domain.dart';

import '../media/media_storage.dart';
import '../storage/record_equality.dart';
import 'backup_media_file.dart';

/// Общее содержимое JSON и потокового ZIP. Вложения кодируются отдельно.
class BackupRestoreData {
  const BackupRestoreData({
    required this.memoryItems,
    required this.shiftSchedules,
    required this.accounts,
    this.recurrenceSeries = const [],
    this.recurrenceExceptions = const [],
    this.financeEntries = const [],
    this.toolData = const ToolDataSnapshot(),
    this.shoppingLists = const [],
    this.shoppingHiddenTemplates = const [],
    this.financeBudgets = const [],
    this.media = const [],
  });

  static const empty =
      BackupRestoreData(memoryItems: [], accounts: [], shiftSchedules: []);

  final List<MemoryItem> memoryItems;
  final List<ShiftSchedule> shiftSchedules;
  final List<AccountItem> accounts;
  final List<RecurrenceSeries> recurrenceSeries;
  final List<RecurrenceOccurrenceException> recurrenceExceptions;
  final List<FinanceEntry> financeEntries;
  final ToolDataSnapshot toolData;

  /// Закупки. Копия, снятая до них, их не содержит — тогда список пуст.
  final List<ShoppingList> shoppingLists;

  /// Убранные заготовки; в копиях до них — пусто.
  final List<ShoppingHiddenTemplate> shoppingHiddenTemplates;

  /// Лимиты; в копиях до них — пусто.
  final List<FinanceBudget> financeBudgets;

  /// Вложения копии. На диск ложатся только в момент восстановления.
  final List<BackupMediaFile> media;

  Set<String> get mediaReferences => mediaReferencesOf(
        items: memoryItems,
        series: recurrenceSeries,
        exceptions: recurrenceExceptions,
      );

  bool get hasMissingMedia {
    final included = MediaStorage.storedNames(media.map((f) => f.fileName));
    return !included.containsAll(MediaStorage.storedNames(mediaReferences));
  }

  Map<String, Object?> toPayload() => {
        'memoryItems': memoryItems.map((item) => item.toJson()).toList(),
        'shiftSchedules': shiftSchedules.map((item) => item.toJson()).toList(),
        'accounts': accounts.map((item) => item.toJson()).toList(),
        'recurrenceSeries':
            recurrenceSeries.map((item) => item.toJson()).toList(),
        'recurrenceExceptions':
            recurrenceExceptions.map((item) => item.toJson()).toList(),
        'financeEntries': financeEntries.map((item) => item.toJson()).toList(),
        'toolData': toolData.toJson(),
        'shoppingLists': [for (final list in shoppingLists) list.toJson()],
        'shoppingHiddenTemplates': [
          for (final template in shoppingHiddenTemplates) template.toJson(),
        ],
        'financeBudgets': [
          for (final budget in financeBudgets) budget.toJson()
        ],
      };

  factory BackupRestoreData.fromPayload(
    Map<String, Object?> decoded, {
    required List<BackupMediaFile> media,
    bool legacy = false,
  }) {
    if (decoded['memoryItems'] is! List ||
        (!legacy &&
            (decoded['shiftSchedules'] is! List ||
                decoded['accounts'] is! List))) {
      throw const FormatException('Incomplete backup');
    }
    final memoryItems =
        (decoded['memoryItems'] as List<dynamic>? ?? const []).map((entry) {
      return MemoryItem.fromJson(Map<String, Object?>.from(entry as Map));
    }).toList();
    final shiftSchedules =
        (decoded['shiftSchedules'] as List<dynamic>? ?? const []).map((entry) {
      return ShiftSchedule.fromJson(Map<String, Object?>.from(entry as Map));
    }).toList();
    final accounts =
        (decoded['accounts'] as List<dynamic>? ?? const []).map((entry) {
      return AccountItem.fromJson(Map<String, Object?>.from(entry as Map));
    }).toList();
    final recurrenceSeries =
        (decoded['recurrenceSeries'] as List<dynamic>? ?? const [])
            .map((entry) {
      return RecurrenceSeries.fromJson(
        Map<String, Object?>.from(entry as Map),
      );
    }).toList();
    final recurrenceExceptions =
        (decoded['recurrenceExceptions'] as List<dynamic>? ?? const [])
            .map((entry) => RecurrenceOccurrenceException.fromJson(
                  Map<String, Object?>.from(entry as Map),
                ))
            .toList();
    final financeEntries =
        (decoded['financeEntries'] as List<dynamic>? ?? const []).map((entry) {
      return FinanceEntry.fromJson(Map<String, Object?>.from(entry as Map));
    }).toList();
    final toolData = ToolDataSnapshot.fromJson(
      Map<String, Object?>.from(decoded['toolData'] as Map? ?? const {}),
    );

    return BackupRestoreData(
      memoryItems: memoryItems,
      shiftSchedules: shiftSchedules,
      accounts: accounts,
      recurrenceSeries: recurrenceSeries,
      recurrenceExceptions: recurrenceExceptions,
      financeEntries: financeEntries,
      toolData: toolData,
      shoppingLists: _shoppingLists(decoded['shoppingLists']),
      shoppingHiddenTemplates:
          _hiddenTemplates(decoded['shoppingHiddenTemplates']),
      financeBudgets: _financeBudgets(decoded['financeBudgets']),
      media: media,
    );
  }

  Map<BackupSection, Iterable<String>> get _identifiers => {
        BackupSection.memories: memoryItems.map((e) => e.id),
        BackupSection.series: recurrenceSeries.map((e) => e.id),
        BackupSection.exceptions: recurrenceExceptions.map((e) => e.id),
        BackupSection.shifts: shiftSchedules.map((e) => e.id),
        BackupSection.finances: financeEntries.map((e) => e.id),
        BackupSection.budgets: financeBudgets.map((e) => e.id),
        BackupSection.shopping: shoppingLists.map((e) => e.id),
        BackupSection.hidden: shoppingHiddenTemplates.map((e) => e.id),
        BackupSection.accounts: accounts.map((e) => e.id),
        BackupSection.calculations: toolData.calculations.map((e) => e.id),
      };

  /// Дубликаты ID иначе затрут друг друга при помещении в индекс.
  /// Проверяем уже разобранные значения до показа окна замены.
  void checkIdentifiers() {
    void check(Iterable<String> ids) {
      final seen = <String>{};
      for (final id in ids) {
        if (id.trim().isEmpty || !seen.add(id)) {
          throw const FormatException('Invalid or duplicate backup ID');
        }
      }
    }

    for (final ids in _identifiers.values) {
      check(ids);
    }
    for (final list in shoppingLists) {
      check(list.items.map((item) => item.id));
    }
    check(media.map((item) => MediaStorage.referenceFor(item.fileName)));
  }

  /// SQLite может отдать строки в другом порядке. Порядок внутри записи,
  /// содержимое полей и число повторов каждой строки должны совпасть.
  bool hasSameRecords(BackupRestoreData other) =>
      _matches(other, skipEmpty: false);

  /// При прерванном переносе могли остаться целые разделы в двух видах.
  bool includesSectionsOf(BackupRestoreData other) =>
      _matches(other, skipEmpty: true);

  bool _matches(BackupRestoreData other, {required bool skipEmpty}) {
    final first = toPayload();
    final second = other.toPayload();
    final defaults = skipEmpty ? empty.toPayload() : null;
    for (final key in first.keys) {
      final a = first[key];
      final b = second[key];
      if (defaults != null && jsonEncode(defaults[key]) == jsonEncode(b)) {
        continue;
      }
      if (a is List && b is List) {
        if (!sameJsonRows(a, b)) return false;
      } else if (jsonEncode(a) != jsonEncode(b)) {
        return false;
      }
    }
    return true;
  }
}

List<ShoppingList> _shoppingLists(Object? raw) => [
      for (final entry in raw as List<dynamic>? ?? const [])
        ShoppingList.fromJson(Map<String, Object?>.from(entry as Map)),
    ];

List<ShoppingHiddenTemplate> _hiddenTemplates(Object? raw) => [
      for (final entry in raw as List<dynamic>? ?? const [])
        ShoppingHiddenTemplate.fromJson(
          Map<String, Object?>.from(entry as Map),
        ),
    ];

List<FinanceBudget> _financeBudgets(Object? raw) => [
      for (final entry in raw as List<dynamic>? ?? const [])
        FinanceBudget.fromJson(Map<String, Object?>.from(entry as Map)),
    ];

enum BackupSection {
  memories,
  series,
  exceptions,
  shifts,
  finances,
  budgets,
  shopping,
  hidden,
  accounts,
  calculations,
  media
}

/// В окно подтверждения попадают только счётчики. Тот же размер списка
/// не означает, что в копии есть те же записи.
class BackupPreview {
  BackupPreview._(this.counts, this.removed, this.missingMedia);
  final Map<BackupSection, int> counts;
  final Map<BackupSection, int> removed;
  final bool missingMedia;

  factory BackupPreview(BackupRestoreData incoming, BackupRestoreData current) {
    final currentIds = current._identifiers;
    final counts = <BackupSection, int>{};
    final removed = <BackupSection, int>{};
    for (final item in incoming._identifiers.entries) {
      final ids = item.value.toSet();
      if (ids.isNotEmpty) counts[item.key] = ids.length;
      final missing =
          currentIds[item.key]!.where((id) => !ids.contains(id)).length;
      if (missing > 0) removed[item.key] = missing;
    }
    if (incoming.media.isNotEmpty) {
      counts[BackupSection.media] = incoming.media.length;
    }
    return BackupPreview._(Map.unmodifiable(counts), Map.unmodifiable(removed),
        incoming.hasMissingMedia);
  }
}
