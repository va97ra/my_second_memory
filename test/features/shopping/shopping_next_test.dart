import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/shopping/state/shopping_lists_controller.dart';
import 'package:ezhednevnik_v2/src/features/shopping/state/shopping_selectors.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/provider_test_support.dart';

final _created = DateTime(2026, 11, 1);

ShoppingList _list(
  String id, {
  DateTime? day,
  int left = 1,
  int bought = 0,
  bool confirmed = false,
}) =>
    ShoppingList(
      id: id,
      plannedOn: day,
      confirmedAt: confirmed ? _created : null,
      items: [
        for (var index = 0; index < left + bought; index++)
          ShoppingItem(
            id: '$id-$index',
            name: 'Товар $index',
            bought: index >= left,
            createdAt: _created,
          ),
      ],
      createdAt: _created,
      updatedAt: _created,
    );

({DateTime? day, int left})? _next(List<ShoppingList> lists) {
  final container = testContainer(overrides: [
    shoppingListsControllerProvider.overrideWithBuild((ref, _) => lists),
  ]);
  return container.read(shoppingNextProvider);
}

void main() {
  final early = DateTime(2026, 11, 20);
  final late = DateTime(2026, 11, 25);

  test('ближайшая закупка — самая ранняя, где ещё есть что купить', () {
    expect(
      _next([
        _list('someday', left: 5),
        _list('late', day: late, left: 3),
        _list('done', day: DateTime(2026, 11, 10), left: 0, bought: 2),
        _list('paid', day: DateTime(2026, 11, 12), confirmed: true),
        _list('early', day: early, left: 2, bought: 1),
      ]),
      (day: early, left: 2),
    );
  });

  test('закупка без даты ждёт после всех, а купленное не напоминает о себе',
      () {
    expect(_next([_list('someday', left: 4)]), (day: null, left: 4));
    expect(_next([_list('done', day: early, left: 0, bought: 3)]), isNull);
    expect(_next([]), isNull);
  });
}
