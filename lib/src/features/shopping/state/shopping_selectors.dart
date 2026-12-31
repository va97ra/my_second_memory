import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/foundation.dart';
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

/// Ближайшая закупка, в которой ещё есть что купить, и сколько в ней осталось.
/// Просроченная ближе завтрашней, а закупки без даты — после всех; `null` —
/// всё куплено.
final shoppingNextProvider = Provider<({DateTime? day, int left})?>((ref) {
  ({DateTime? day, int left})? nearest;
  for (final list in ref.watch(shoppingListsControllerProvider)) {
    final left = list.items.length - list.boughtItems.length;
    if (list.isConfirmed || left == 0) continue;
    final day = list.plannedOn;
    final best = nearest?.day;
    if (nearest == null ||
        (day != null && (best == null || day.isBefore(best)))) {
      nearest = (day: day, left: left);
    }
  }
  return nearest;
});

/// Список покупок, сетка и шкала дня используют одну дату закупки.
final _shoppingByDayProvider = Provider<Map<int, List<ShoppingList>>>((ref) {
  final byDay = <int, List<ShoppingList>>{};
  for (final list in ref.watch(shoppingListsControllerProvider)) {
    if (list.plannedOn case final date?) {
      (byDay[dateKey(date)] ??= []).add(list);
      if (list.continuesNextDay) {
        (byDay[dateKey(calendarDayOffset(date, 1))] ??= []).add(list);
      }
    }
  }
  return byDay;
});

/// Цена или галочка не меняют набор дней. Календарю не придётся заново
/// вычислять смены и праздники всего года при правке строки покупки.
@immutable
class ShoppingDays {
  ShoppingDays._(Iterable<int> keys) : dates = Set.unmodifiable(keys);
  final Set<int> dates;

  @override
  bool operator ==(Object other) =>
      other is ShoppingDays && setEquals(dates, other.dates);

  @override
  int get hashCode => Object.hashAllUnordered(dates);
}

final shoppingDaysProvider = Provider<ShoppingDays>(
    (ref) => ShoppingDays._(ref.watch(_shoppingByDayProvider).keys));

/// Закупки одного дня — то, что показывает календарь.
final shoppingListsForDayProvider =
    Provider.autoDispose.family<List<ShoppingList>, DateTime>((ref, day) {
  final lists = ref.watch(_shoppingByDayProvider)[dateKey(day)];
  return lists == null ? const [] : List.unmodifiable(lists);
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
