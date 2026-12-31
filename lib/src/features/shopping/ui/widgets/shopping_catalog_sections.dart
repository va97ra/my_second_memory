import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';

import '../../state/shopping_picks_controller.dart';

/// Раздел заготовок: стабильный ключ, подпись и товары.
typedef ShoppingSection = ({String id, String title, List<String> items});

/// Ключ раздела «Часто берёшь»: своё туда не относят, он собирается сам.
const shoppingFrequentSectionId = 'frequent';

/// Разделы заготовок: сначала частое из прошлых закупок, за ним отделы, которые
/// человек завёл сам, потом стартовый набор, к каждому разделу — своё, что он
/// сам к нему отнёс. Свой отдел без единого товара не показывается. Товар,
/// стоящий в «Часто берёшь», в своём разделе не повторяется. Новый товар из
/// [picks] стоит в своём разделе первым, хотя в закупку ещё не положен.
List<ShoppingSection> shoppingCatalogSections(
  AppStrings strings, {
  required ShoppingCatalog catalog,
  required DateTime now,
  Set<String> hidden = const {},
  List<ShoppingPick> picks = const [],
}) {
  final frequent = [
    for (final entry in catalog.frequent(
      since: now.subtract(const Duration(days: 60)),
      excluding: hidden,
    ))
      entry.name,
  ];
  // Убранное не показывается нигде: ни в частом, ни в своём разделе.
  // Вписанное снова руками возвращается сразу.
  final shown = {...hidden, for (final name in frequent) shoppingNameKey(name)}
    ..removeAll([
      for (final pick in picks)
        if (pick.section != null) shoppingNameKey(pick.name),
    ]);
  List<String> goodsOf(String id, [List<String> starter = const []]) => [
        for (final name in [
          for (final pick in picks)
            if (pick.section == id) pick.name,
          ...starter,
          ...catalog.namesIn(id),
        ])
          if (shown.add(shoppingNameKey(name))) name,
      ];
  final own = [
    for (final id in {
      for (final pick in picks) pick.section,
      ...catalog.ownSections,
    })
      if (OwnShoppingSection.titleOf(id) case final title?)
        (id: id!, title: title, items: goodsOf(id)),
  ]..sort(
      (a, b) => shoppingNameKey(a.title).compareTo(shoppingNameKey(b.title)));
  return [
    if (frequent.isNotEmpty)
      (
        id: shoppingFrequentSectionId,
        title: strings.shoppingFrequent,
        items: frequent
      ),
    for (final section in own)
      if (section.items.isNotEmpty) section,
    for (final section in strings.shoppingStarterCatalog)
      (
        id: section.id,
        title: section.title,
        items: goodsOf(section.id, section.items),
      ),
  ];
}
