import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/chrome/main_page_header.dart';
import '../../../../shared/ui/memory_filter_button.dart';
import '../../../../shared/ui/record_search_field.dart';

/// Шапка ленты и записок: что на странице, поиск и фильтр. Нажатие на день
/// открывает выбор другого дня.
class FeedHeader extends StatelessWidget {
  const FeedHeader({
    super.key,
    required this.hint,
    required this.title,
    required this.live,
    required this.filter,
    required this.filters,
    required this.onFilterSelected,
    required this.searching,
    required this.searchHint,
    required this.onToggleSearch,
    required this.searchQuery,
    required this.onSearch,
    this.onPickDate,
    this.onGoToToday,
  });

  /// Подсказка страницы.
  final String hint;
  final String title;
  final String? live;
  final FeedFilter filter;

  /// Какие фильтры предлагает эта страница.
  final List<FeedFilter> filters;
  final ValueChanged<FeedFilter> onFilterSelected;

  /// Открыт ли поиск. Строка поиска встаёт на место названия.
  final bool searching;

  /// Где ищет поиск этой страницы.
  final String searchHint;
  final VoidCallback onToggleSearch;
  final String searchQuery;
  final ValueChanged<String> onSearch;
  final VoidCallback? onPickDate;

  /// Возврат к сегодняшнему дню со страницы всех дат. На странице дня он
  /// стоит в карточке дня.
  final VoidCallback? onGoToToday;

  @override
  Widget build(BuildContext context) => MainPageHeader(
        rowKey: const ValueKey('feed_header_card'),
        hint: searching ? AppStrings.of(context).searchPageHint : hint,
        actions: [
          if (onGoToToday case final goToToday?)
            IconButton(
              key: const ValueKey('feed_return_to_today'),
              tooltip: AppStrings.of(context).backToToday,
              onPressed: goToToday,
              icon: const Icon(AppIcons.today, size: 22),
              style: notebookIconButtonStyle(),
            ),
          IconButton(
            key: const ValueKey('feed_search'),
            tooltip:
                searching ? AppStrings.of(context).closeSearch : searchHint,
            onPressed: onToggleSearch,
            icon: Icon(
              searching ? Icons.close_rounded : AppIcons.search,
              size: 22,
            ),
            style: notebookIconButtonStyle(),
          ),
          MemoryFilterButton(
            selected: filter,
            onSelected: onFilterSelected,
            filters: filters,
          ),
        ],
        center: searching
            ? RecordSearchField(
                query: searchQuery,
                hint: searchHint,
                onChanged: onSearch,
              )
            : _title(),
      );

  Widget _title() {
    final title = NotebookHeaderTitle(
      title: Text(this.title),
      live: live == null ? null : Text(live!),
    );
    if (onPickDate == null) return title;
    return NotebookPressable(
      key: const ValueKey('feed_pick_date'),
      onTap: onPickDate,
      child: title,
    );
  }
}
