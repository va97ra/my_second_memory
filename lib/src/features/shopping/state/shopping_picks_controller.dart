import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'shopping_selectors.dart';

/// Товар, выбранный на полке, но ещё не положенный в корзину.
///
/// [section] есть только у нового товара: у взятого из каталога раздел свой.
typedef ShoppingPick = ({String name, String quantity, String? section});

/// Что выбрано на полке для закупки. Живёт, пока открыта её карточка: полку
/// можно закрыть и открыть снова, выбранное останется.
final shoppingPicksProvider = NotifierProvider.autoDispose
    .family<ShoppingPicksController, List<ShoppingPick>, String>(
  ShoppingPicksController.new,
);

class ShoppingPicksController extends Notifier<List<ShoppingPick>> {
  ShoppingPicksController(this.listId);

  final String listId;

  @override
  List<ShoppingPick> build() => const [];

  /// Ещё один. Первый раз товар берут столько, сколько брали в прошлый.
  void more(String name) {
    final at = _indexOf(name);
    if (at >= 0) {
      return _replace(at, shoppingQuantityStep(state[at].quantity, up: true));
    }
    final last = ref.read(shoppingCatalogProvider).entryFor(name)?.quantity;
    state = [
      ...state,
      (
        name: name,
        quantity: last == null || last.isEmpty ? '1' : last,
        section: null,
      ),
    ];
  }

  /// На один меньше. Дошло до нуля — товар снова просто стоит на полке.
  void less(String name) {
    final at = _indexOf(name);
    if (at < 0) return;
    _replace(at, shoppingQuantityStep(state[at].quantity, up: false));
  }

  /// Новый товар, которого в каталоге ещё нет.
  void addNew(Iterable<ShoppingInputLine> lines, {required String section}) {
    final added = {
      for (final line in lines) shoppingNameKey(line.name): line,
    };
    state = [
      for (final pick in state)
        if (!added.containsKey(shoppingNameKey(pick.name))) pick,
      for (final line in added.values)
        (
          name: line.name,
          quantity: line.quantity.isEmpty ? '1' : line.quantity,
          section: section,
        ),
    ];
  }

  void clear() => state = const [];

  int _indexOf(String name) {
    final key = shoppingNameKey(name);
    return state.indexWhere((pick) => shoppingNameKey(pick.name) == key);
  }

  void _replace(int at, String? quantity) => state = [
        for (final (index, pick) in state.indexed)
          if (index != at)
            pick
          else if (quantity != null)
            (name: pick.name, quantity: quantity, section: pick.section),
      ];
}
