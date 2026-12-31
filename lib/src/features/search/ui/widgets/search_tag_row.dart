import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/search_providers.dart';

/// Теги страницы под строкой поиска. Нажатие дописывает тег к набранному.
class SearchTagRow extends ConsumerWidget {
  const SearchTagRow({
    super.key,
    required this.section,
    required this.query,
    required this.onSearch,
  });

  final SearchSection section;
  final String query;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tags = ref.watch(sectionTagsProvider((section, query)));
    if (tags.isEmpty) return const SizedBox(width: double.infinity);
    return SizedBox(
      // Высота ряда растёт вместе с текстом, но клавиша не ниже пальца.
      height: 12 + MediaQuery.textScalerOf(context).scale(14).clamp(22, 60) * 2,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        itemCount: tags.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, index) => KeycapChip(
          key: ValueKey('tag_${Hashtags.normalize(tags[index].name)}'),
          label: '#${tags[index].name}',
          detail: '${tags[index].count}',
          onTap: () {
            FocusScope.of(context).unfocus();
            onSearch(Hashtags.complete(query.trim(), tags[index].name));
          },
        ),
      ),
    );
  }
}
