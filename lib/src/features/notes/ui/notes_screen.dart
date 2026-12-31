import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../navigation/page_navigation.dart';
import '../../home_feed/home_feed.dart';
import '../../memory_items/memory_items.dart';
import '../../search/search.dart';
import '../state/notes_view_provider.dart';
import 'widgets/notes_add_button.dart';
import 'widgets/notes_grid.dart';

/// Окно записок: та же шапка, что у ленты, под ней карточки, внизу плюс.
class NotesScreen extends ConsumerWidget {
  const NotesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final loadState = ref.watch(memoryItemsLoadProvider);
    final view = ref.watch(notesViewProvider);
    final controller = ref.read(notesViewProvider.notifier);
    final notes = ref.watch(notesIdsProvider);

    final content = Column(
      children: [
        FeedHeader(
          hint: strings.notesPageHint,
          searching: view.searching,
          searchHint: strings.searchNotes,
          onToggleSearch: controller.toggleSearch,
          searchQuery: view.searchQuery,
          onSearch: controller.search,
          title: strings.notes,
          live: notes.active.isEmpty
              ? null
              : strings.notesCount(notes.active.length),
          filter: view.filter,
          filters: ref.watch(notesFiltersProvider),
          onFilterSelected: controller.selectFilter,
        ),
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              SectionSearch(
                section: SearchSection.notes,
                bar: view.search,
                onSearch: controller.search,
                found: notes.active.isNotEmpty || notes.done.isNotEmpty,
                child: switch (loadState) {
                  AsyncError() => Center(child: Text(strings.loadFailed)),
                  AsyncLoading() =>
                    const Center(child: CircularProgressIndicator()),
                  _ => NotesGrid(notes: notes),
                },
              ),
              if (!view.hasQuery)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: NotesGrid.addButtonInset,
                  child: Center(
                    child: NotesAddButton(
                      onPressed: () => context.openPage('/memory/note/new'),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );

    return FeedPageShell(
      page: content,
    );
  }
}
