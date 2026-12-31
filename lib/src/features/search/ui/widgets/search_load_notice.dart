import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/search_providers.dart';
import '../search_labels.dart';

/// Какие разделы не прочитались. Сбой одного не прячет найденное в остальных.
class SearchLoadNotice extends ConsumerWidget {
  const SearchLoadNotice({super.key, required this.failed});

  final List<SearchSection> failed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final labels = failed.map((section) => section.label(strings));
    final message = '${strings.searchUnavailable} · ${labels.join(', ')}';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(children: [
        Expanded(
            child: Semantics(
          liveRegion: true,
          child: Tooltip(
              message: message,
              child: Text(message,
                  style: Theme.of(context).textTheme.labelMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis)),
        )),
        IconButton(
          key: const ValueKey('search_retry'),
          tooltip: strings.retry,
          icon: const Icon(Icons.refresh_rounded),
          onPressed: () => retrySearchSources(ref),
        ),
      ]),
    );
  }
}
