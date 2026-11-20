import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'shopping_lists_controller.dart';

/// Вкладка «Покупки»: что впереди и что уже подтверждено, идентификаторами.
///
/// Впереди будущее сверху (решение владельца 9 ноября 2026 для всего
/// приложения): закупки без даты — самое дальнее «когда-нибудь», под ними
/// дни от позднего к раннему. Подтверждённые — от свежих к старым.
final shoppingTabProvider =
    Provider<({List<String> ahead, List<String> confirmed})>((ref) {
  final lists = ref.watch(shoppingListsControllerProvider);
  final ahead = [
    for (final list in lists)
      if (!list.isConfirmed) list,
  ]..sort(_newestPlanFirst);
  final confirmed = [
    for (final list in lists)
      if (list.isConfirmed) list,
  ]..sort((a, b) => b.confirmedAt!.compareTo(a.confirmedAt!));
  return (
    ahead: [for (final list in ahead) list.id],
    confirmed: [for (final list in confirmed) list.id],
  );
});

/// Закупки одного дня — то, что показывает календарь.
final shoppingListsForDayProvider =
    Provider.family<List<ShoppingList>, DateTime>((ref, day) {
  final date = DateTime(day.year, day.month, day.day);
  return ref.watch(
    shoppingListsControllerProvider.select((lists) => [
          for (final list in lists)
            if (list.plannedOn == date) list,
        ]),
  );
});

/// Каталог товаров, выведенный из всех закупок.
final shoppingCatalogProvider = Provider<ShoppingCatalog>((ref) {
  return ShoppingCatalog.fromHistory(
    ref.watch(shoppingListsControllerProvider),
  );
});

int _newestPlanFirst(ShoppingList a, ShoppingList b) {
  final aDay = a.plannedOn;
  final bDay = b.plannedOn;
  if (aDay == null || bDay == null) {
    if (aDay != bDay) return aDay == null ? -1 : 1;
    return b.createdAt.compareTo(a.createdAt);
  }
  final byDay = bDay.compareTo(aDay);
  if (byDay != 0) return byDay;
  return (b.startMinutes ?? -1).compareTo(a.startMinutes ?? -1);
}
