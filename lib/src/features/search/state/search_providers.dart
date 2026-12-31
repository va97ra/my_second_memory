import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../accounts/accounts.dart';
import '../../finance/finance.dart';
import '../../memory_items/memory_items.dart';
import '../../recurrence/recurrence.dart';
import '../../shift_schedules/shift_schedules.dart';
import '../../shopping/shopping.dart';

/// Лупа страницы и слово, которое в ней набрано.
typedef SectionQuery = (SearchSection section, String query);

/// Записи одного раздела. Лупа читает только свой: ради слова в ленте
/// незачем расшифровывать аккаунты.
final _indexProvider = Provider.autoDispose
    .family<SearchIndex, SearchSection>((ref, section) => SearchIndex(
          switch (section) {
            SearchSection.feed => [
                for (final item in ref.watch(memoryItemsIndexProvider
                    .select((index) => index.byId.values)))
                  if (!item.isUndated && !item.isArchived)
                    SearchRecord.memory(item),
                for (final item in ref.watch(nextRecurrenceItemsProvider))
                  SearchRecord.memory(item),
              ],
            SearchSection.notes =>
              ref.watch(undatedNotesProvider).map(SearchRecord.memory),
            SearchSection.archive =>
              ref.watch(archivedMemoryItemsProvider).map(SearchRecord.memory),
            SearchSection.finance =>
              ref.watch(financeControllerProvider).map(SearchRecord.finance),
            SearchSection.budgets => ref
                .watch(financeBudgetsControllerProvider)
                .map(SearchRecord.budget),
            SearchSection.shopping => ref
                .watch(shoppingListsControllerProvider)
                .map(SearchRecord.shopping),
            SearchSection.accounts =>
              ref.watch(accountsControllerProvider).map(SearchRecord.account),
            SearchSection.shifts => ref
                .watch(shiftSchedulesControllerProvider)
                .map(SearchRecord.shift),
          },
        ));

/// Что нашлось в разделе, новое сверху.
final foundRecordsProvider = Provider.autoDispose
    .family<List<SearchRecord>, SectionQuery>(
        (ref, key) => ref.watch(_indexProvider(key.$1)).find(key.$2.trim()));

/// Сеткам ленты и записок нужны только идентификаторы: порядком и фильтром
/// по-прежнему владеет сетка.
final matchingRecordIdsProvider =
    Provider.autoDispose.family<Set<String>, SectionQuery>((ref, key) => {
          for (final record in ref.watch(foundRecordsProvider(key))) record.id,
        });

/// Где ещё есть это слово, если на самой странице его нет. Своё, скрытое
/// фильтром страницы, стоит первым.
final foundElsewhereProvider = Provider.autoDispose
    .family<List<SearchRecord>, SectionQuery>((ref, key) => [
          for (final section in {key.$1, ...SearchSection.values})
            ...ref.watch(foundRecordsProvider((section, key.$2))),
        ]);

/// Теги раздела под его лупой: пока слово не набрано — все, частые первыми,
/// потом подходящие к набранному.
final sectionTagsProvider =
    Provider.autoDispose.family<List<TagCount>, SectionQuery>((ref, key) {
  final index = ref.watch(_indexProvider(key.$1));
  final term = key.$2.trim();
  if (term.isEmpty || term == '#') return index.tags;
  final fragment = Hashtags.lastFragment(term);
  if (fragment == null ||
      (fragment != '#' && Hashtags.nameOf(fragment) == null)) {
    return const [];
  }
  final typed = Hashtags.normalize(fragment);
  return index
      .suggest(typed)
      .where((tag) => Hashtags.normalize(tag.name) != typed)
      .toList(growable: false);
});

typedef _Source = ({
  List<ProviderOrFamily> controllers,
  FutureProvider<void> load,
});

final _memory = (
  controllers: [memoryItemsControllerProvider],
  load: memoryItemsLoadProvider,
);

/// Откуда берутся записи раздела. Контроллер хранит Future загрузки, поэтому
/// повтор сбрасывает и его, а не только перечитывает тот же Future.
final Map<SearchSection, List<_Source>> _sources = {
  SearchSection.feed: [
    _memory,
    (
      controllers: [
        recurrenceExceptionControllerProvider,
        recurrenceSeriesControllerProvider,
      ],
      load: recurrenceLoadProvider,
    ),
  ],
  SearchSection.notes: [_memory],
  SearchSection.archive: [_memory],
  SearchSection.finance: [
    (
      controllers: [financeControllerProvider],
      load: financeEntriesLoadProvider,
    ),
  ],
  SearchSection.budgets: [
    (
      controllers: [financeBudgetsControllerProvider],
      load: financeBudgetsLoadProvider,
    ),
  ],
  SearchSection.shopping: [
    (
      controllers: [shoppingListsControllerProvider],
      load: shoppingListsLoadProvider,
    ),
  ],
  SearchSection.accounts: [
    (controllers: [accountsControllerProvider], load: accountsLoadProvider),
  ],
  SearchSection.shifts: [
    (
      controllers: [shiftSchedulesControllerProvider],
      load: shiftSchedulesLoadProvider,
    ),
  ],
};

typedef SearchLoad = ({bool loading, List<SearchSection> failed});

/// Все ли разделы уже можно обыскать: «не найдено» честно только тогда.
final searchLoadProvider = Provider.autoDispose<SearchLoad>((ref) {
  var loading = false;
  final failed = <SearchSection>[];
  for (final MapEntry(key: section, value: sources) in _sources.entries) {
    final states = [for (final source in sources) ref.watch(source.load)];
    loading |= states.any((state) => state.isLoading);
    if (states.any((state) => state.hasError && !state.isLoading)) {
      failed.add(section);
    }
  }
  return (loading: loading, failed: failed);
});

/// Читает заново только то, что не прочиталось.
void retrySearchSources(WidgetRef ref) {
  final failed = {
    for (final section in ref.read(searchLoadProvider).failed)
      for (final source in _sources[section]!)
        if (ref.read(source.load).hasError) source,
  };
  for (final source in failed) {
    source.controllers.forEach(ref.invalidate);
    ref.invalidate(source.load);
  }
}
