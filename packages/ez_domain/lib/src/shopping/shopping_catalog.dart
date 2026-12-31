import 'shopping_input.dart';
import 'shopping_list.dart';
import 'shopping_section.dart';

/// Товар, который уже попадал в закупки: с прошлым количеством и ценой.
class ShoppingCatalogEntry {
  const ShoppingCatalogEntry({
    required this.name,
    required this.quantity,
    required this.price,
    required this.boughtCount,
    required this.lastUsed,
    this.section,
  });

  final String name;
  final String quantity;
  final String? price;

  /// Сколько раз его купили.
  final int boughtCount;
  final DateTime lastUsed;

  /// Раздел, к которому товар относили в последний раз.
  final String? section;
}

/// Каталог товаров, выведенный из самих закупок.
///
/// Отдельного справочника нет: он стал бы второй копией того, что уже лежит
/// в закупках, и разошёлся бы с ними. Новое название попадает в каталог тем,
/// что его один раз написали в закупке.
class ShoppingCatalog {
  ShoppingCatalog._(this._entries);

  factory ShoppingCatalog.fromHistory(Iterable<ShoppingList> lists) {
    final entries = <String, ShoppingCatalogEntry>{};
    final ordered = [...lists]
      ..sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
    for (final list in ordered) {
      for (final item in list.items.reversed) {
        final key = shoppingNameKey(item.name);
        final previous = entries[key];
        entries[key] = ShoppingCatalogEntry(
          name: item.name,
          quantity: item.quantity,
          price: item.total?.toString() ?? previous?.price,
          boughtCount: (previous?.boughtCount ?? 0) + (item.bought ? 1 : 0),
          lastUsed: list.updatedAt,
          section: item.section ?? previous?.section,
        );
      }
    }
    return ShoppingCatalog._(entries);
  }

  final Map<String, ShoppingCatalogEntry> _entries;

  ShoppingCatalogEntry? entryFor(String name) =>
      _entries[shoppingNameKey(name)];

  /// Своё из раздела [section]: то, что человек сам отнёс к нему.
  List<String> namesIn(String section) => [
        for (final entry in _entries.values)
          if (entry.section == section) entry.name,
      ]..sort((a, b) => shoppingNameKey(a).compareTo(shoppingNameKey(b)));

  /// Отделы, которые человек завёл сам. Отдел живёт, пока в нём есть товар.
  Set<String> get ownSections => {
        for (final entry in _entries.values)
          if (OwnShoppingSection.titleOf(entry.section) != null) entry.section!,
      };

  /// Самое частое из купленного с [since], без того, что уже в списке.
  List<ShoppingCatalogEntry> frequent({
    required DateTime since,
    Set<String> excluding = const {},
    int limit = 8,
  }) {
    final candidates = [
      for (final entry in _entries.values)
        if (entry.boughtCount > 0 &&
            !entry.lastUsed.isBefore(since) &&
            !excluding.contains(shoppingNameKey(entry.name)))
          entry,
    ]..sort((a, b) {
        final byCount = b.boughtCount.compareTo(a.boughtCount);
        return byCount != 0 ? byCount : b.lastUsed.compareTo(a.lastUsed);
      });
    return candidates.take(limit).toList();
  }

  /// Названия, подходящие к набранному: сначала точно такое, потом уже
  /// покупавшиеся и из стартового набора. Совпадение с начала слова идёт
  /// раньше совпадения в середине.
  List<String> suggest(
    String query, {
    Iterable<String> starter = const [],
    Set<String> excluding = const {},
    int limit = 5,
  }) {
    final needle = shoppingNameKey(query);
    if (needle.isEmpty) return const [];
    final seen = <String>{...excluding};
    final exact = <String>[];
    final prefixed = <String>[];
    final contained = <String>[];
    final history = [..._entries.values]
      ..sort((a, b) => b.lastUsed.compareTo(a.lastUsed));
    for (final name in [for (final entry in history) entry.name, ...starter]) {
      final key = shoppingNameKey(name);
      if (!seen.add(key)) continue;
      if (key == needle) {
        exact.add(name);
      } else if (key.startsWith(needle) || key.contains(' $needle')) {
        prefixed.add(name);
      } else if (key.contains(needle)) {
        contained.add(name);
      }
    }
    return [...exact, ...prefixed, ...contained].take(limit).toList();
  }
}
