import '../accounts/account_item.dart';
import '../feed/memory_search.dart';
import '../finance/finance_budget.dart';
import '../finance/finance_entry.dart';
import '../memory/memory_item.dart';
import '../shifts/shift_schedule.dart';
import '../shopping/shopping_list.dart';
import '../shopping/shopping_section.dart';
import 'hashtags.dart';
import 'search_text.dart';

enum SearchSection {
  feed,
  notes,
  finance,
  budgets,
  shopping,
  accounts,
  shifts,
  archive
}

/// Адрес результата и поля, допустимые для показа в поиске.
/// Из аккаунта сюда попадает только название сервиса.
class SearchRecord {
  SearchRecord._(this.section, this.id, this.text, this._sortDate,
      {this.date, this.operation});

  factory SearchRecord.memory(MemoryItem item) {
    final section = item.isArchived
        ? SearchSection.archive
        : item.isUndated
            ? SearchSection.notes
            : SearchSection.feed;
    return SearchRecord._(
      section,
      item.id,
      SearchText.memory(item),
      item.isUndated ? item.updatedAt : item.memoryDate,
      date: item.isUndated ? null : item.memoryDate,
    );
  }

  factory SearchRecord.finance(FinanceEntry entry) => SearchRecord._(
        SearchSection.finance,
        entry.id,
        SearchText(entry.category, entry.description),
        entry.occurredOn,
        date: entry.occurredOn,
        operation: entry,
      );

  factory SearchRecord.budget(FinanceBudget budget) => SearchRecord._(
        SearchSection.budgets,
        budget.id,
        SearchText(budget.name, ''),
        budget.updatedAt,
      );

  factory SearchRecord.shopping(ShoppingList list) => SearchRecord._(
        SearchSection.shopping,
        list.id,
        SearchText(
            list.title,
            [
              for (final item in list.items) ...[
                item.name,
                if (OwnShoppingSection.titleOf(item.section)
                    case final section?)
                  section,
              ],
            ].join(' · ')),
        list.plannedOn ?? list.updatedAt,
        date: list.plannedOn,
      );

  factory SearchRecord.account(AccountItem account) => SearchRecord._(
        SearchSection.accounts,
        account.id,
        SearchText(account.serviceName, ''),
        account.updatedAt,
      );

  factory SearchRecord.shift(ShiftSchedule shift) => SearchRecord._(
        SearchSection.shifts,
        shift.id,
        SearchText(shift.organizationName, ''),
        shift.startDate,
        date: shift.startDate,
      );

  final SearchSection section;
  final String id;
  final SearchText text;
  final DateTime _sortDate;
  final DateTime? date;

  /// Ссылка на неизменяемую операцию журнала, без копирования суммы и валюты.
  final FinanceEntry? operation;
}

typedef TagCount = ({String name, int count});

/// Записи одного раздела, готовые к поиску. На диск не пишется, собирается
/// заново при смене источника.
class SearchIndex {
  SearchIndex(Iterable<SearchRecord> records)
      : _records = {
          for (final record in records) record.id: record,
        }.values.toList(growable: false)
          ..sort(_compare);

  final List<SearchRecord> _records;

  /// Теги раздела по частоте. Повтор тега внутри записи не считается.
  late final List<TagCount> tags = _countTags();

  /// Новое сверху.
  static int _compare(SearchRecord a, SearchRecord b) {
    final byDate = b._sortDate.compareTo(a._sortDate);
    return byDate != 0 ? byDate : a.id.compareTo(b.id);
  }

  List<SearchRecord> find(String query) {
    final search = MemorySearch(query);
    if (search.isEmpty || query.trim() == '#') return const [];
    return List.unmodifiable(
      _records.where((record) => search.matchesText(record.text)),
    );
  }

  Iterable<TagCount> suggest(String fragment) {
    final key = Hashtags.normalize(fragment);
    return tags.where((tag) => Hashtags.normalize(tag.name).startsWith(key));
  }

  List<TagCount> _countTags() {
    final counts = <String, TagCount>{};
    for (final record in _records) {
      for (final tag in record.text.tags.entries) {
        final old = counts[tag.key];
        counts[tag.key] =
            (name: old?.name ?? tag.value, count: (old?.count ?? 0) + 1);
      }
    }
    return List.unmodifiable(counts.values.toList()
      ..sort((a, b) {
        final byCount = b.count.compareTo(a.count);
        return byCount != 0
            ? byCount
            : Hashtags.normalize(a.name).compareTo(Hashtags.normalize(b.name));
      }));
  }
}
