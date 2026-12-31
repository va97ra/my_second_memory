import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'search_elsewhere.dart';
import 'search_tag_row.dart';

/// Лупа страницы. Ищет только на ней: под строкой её теги, ниже её же
/// карточки. Пустая строка ничего не ищет, и под ней обычная страница.
class SectionSearch extends StatelessWidget {
  const SectionSearch({
    super.key,
    required this.section,
    required this.bar,
    required this.onSearch,
    required this.found,
    required this.child,
  });

  final SearchSection section;
  final MemorySearchBar bar;
  final ValueChanged<String> onSearch;

  /// Осталось ли что-нибудь на странице после поиска.
  final bool found;

  /// Сама страница, уже отобранная по запросу.
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          AnimatedSize(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 170),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: bar.isOpen
                ? SearchTagRow(
                    section: section,
                    query: bar.query,
                    onSearch: onSearch,
                  )
                : const SizedBox(width: double.infinity),
          ),
          Expanded(
            child: bar.hasQuery && !found
                ? SearchElsewhere(section: section, query: bar.query)
                : child,
          ),
        ],
      );
}
