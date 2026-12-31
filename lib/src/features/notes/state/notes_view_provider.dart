import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../memory_items/memory_items.dart';
import '../../search/search.dart';

/// Что человек выбрал в окне записок: фильтр и поиск.
@immutable
class NotesViewState {
  const NotesViewState({
    this.filter = FeedFilter.all,
    this.search = const MemorySearchBar(),
  });

  final FeedFilter filter;
  final MemorySearchBar search;

  bool get searching => search.isOpen;
  String get searchQuery => search.query;
  bool get hasQuery => search.hasQuery;

  NotesViewState copyWith({
    FeedFilter? filter,
    MemorySearchBar? search,
  }) {
    return NotesViewState(
      filter: filter ?? this.filter,
      search: search ?? this.search,
    );
  }
}

class NotesViewController extends Notifier<NotesViewState> {
  @override
  NotesViewState build() => const NotesViewState();

  void toggleSearch() => state = state.copyWith(search: state.search.toggled());

  void search(String query) =>
      state = state.copyWith(search: state.search.withQuery(query));

  void selectFilter(FeedFilter filter) =>
      state = state.copyWith(filter: filter);
}

final notesViewProvider = NotifierProvider<NotesViewController, NotesViewState>(
  NotesViewController.new,
);

/// Какие фильтры предлагает окно записок: все, в работе, выполненные и только
/// те виды, что есть среди записок. Даты у записок нет, поэтому фильтров по
/// периоду здесь нет. Выбранный фильтр остаётся в списке, даже если записок
/// этого вида больше нет: иначе его не снять.
final notesFiltersProvider = Provider<List<FeedFilter>>((ref) {
  final types = {for (final item in ref.watch(undatedNotesProvider)) item.type};
  final selected = ref.watch(notesViewProvider.select((view) => view.filter));
  return [
    FeedFilter.all,
    FeedFilter.active,
    FeedFilter.done,
    for (final filter in FeedFilter.byMemoryType)
      if (types.contains(filter.memoryType) || filter == selected) filter,
  ];
});

/// Какие записки лежат в окне: в работе и выполненные. Окно держит только
/// идентификаторы, а саму запись каждая карточка читает из общего хранилища.
final notesIdsProvider =
    Provider<({List<String> active, List<String> done})>((ref) {
  final view = ref.watch(notesViewProvider);
  final matches = view.hasQuery
      ? ref.watch(
          matchingRecordIdsProvider((SearchSection.notes, view.searchQuery)))
      : null;
  final sealing = ref.watch(sealingItemsProvider);
  final notes = splitDoneItems(
    ref.watch(undatedNotesProvider).where(
          (item) =>
              matchesFeedFilter(item, view.filter, sealing: sealing) &&
              (matches == null || matches.contains(item.id)),
        ),
    view.filter,
    sealing: sealing,
  );
  return (
    active: [for (final item in notes.active) item.id],
    done: [for (final item in notes.done) item.id],
  );
});
