import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../navigation/page_navigation.dart';
import '../../finance/finance.dart';

Future<void> openSearchResult(
    BuildContext context, WidgetRef ref, SearchRecord record) async {
  FocusScope.of(context).unfocus();
  final id = Uri.encodeComponent(record.id);
  Future<void> open(String path) => context.openPage<void>(path);
  await switch (record.section) {
    SearchSection.notes => open('/memory/item/$id?panel=notes'),
    SearchSection.feed => open('/memory/item/$id?panel=feed'),
    SearchSection.archive => open('/memory/item/$id?panel=settings'),
    SearchSection.shopping => open('/shopping/item/$id'),
    SearchSection.accounts => open('/tools/accounts/item/$id'),
    SearchSection.shifts => open('/settings/shifts/item/$id'),
    SearchSection.budgets => open(financeBudgetLocation(record.id)),
    SearchSection.finance => openFinanceEntryById(context, ref, record.id),
  };
}
