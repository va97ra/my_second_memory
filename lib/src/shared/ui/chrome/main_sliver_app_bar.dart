import 'package:flutter/material.dart';

import 'main_page_header.dart';

/// Шапка главной страницы внутри прокрутки.
class MainSliverAppBar extends StatelessWidget {
  const MainSliverAppBar({
    required this.title,
    this.live,
    this.backLocation,
    this.hint,
    this.actions = const [],
    this.last,
    super.key,
  });

  final String title;
  final String? live;
  final String? backLocation;
  final String? hint;
  final List<Widget> actions;
  final Widget? last;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
        child: MainPageHeader(
          title: title,
          live: live,
          backLocation: backLocation,
          hint: hint,
          actions: actions,
          last: last,
        ),
      );
}
