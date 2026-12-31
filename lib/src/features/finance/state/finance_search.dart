import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../search/search.dart';

/// Лупа финансов. Открытая остаётся открытой, пока её не закроют: из
/// найденной операции возвращаются к находкам.
final financeSearchProvider =
    NotifierProvider<FinanceSearchController, MemorySearchBar>(
  FinanceSearchController.new,
);

class FinanceSearchController extends Notifier<MemorySearchBar> {
  @override
  MemorySearchBar build() => const MemorySearchBar();

  void toggle() => state = state.toggled();

  void search(String query) => state = state.withQuery(query);
}

/// Найденное за всё время, месяц за месяцем и по валютам: у каждого месяца
/// свой итог, только по найденным операциям.
final financeFoundProvider =
    Provider.autoDispose<List<SearchMonthTotal>>((ref) {
  final search = ref.watch(financeSearchProvider);
  if (!search.hasQuery) return const [];
  final found =
      ref.watch(foundRecordsProvider((SearchSection.finance, search.query)));
  return searchMonthlyTotals(found.map((record) => record.operation!));
});
