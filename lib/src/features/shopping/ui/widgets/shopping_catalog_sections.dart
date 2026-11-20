import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';

/// Раздел заготовок: стабильный ключ, подпись и товары.
typedef ShoppingSection = ({String id, String title, List<String> items});

/// Ключ раздела «Часто берёшь»: своё туда не относят, он собирается сам.
const shoppingFrequentSectionId = 'frequent';

/// Разделы заготовок: сначала частое из прошлых закупок, потом стартовый
/// набор, к каждому разделу — своё, что человек сам к нему отнёс. Товар,
/// стоящий в «Часто берёшь», в своём разделе не повторяется.
List<ShoppingSection> shoppingCatalogSections(
  AppStrings strings, {
  required ShoppingCatalog catalog,
  required DateTime now,
  Set<String> hidden = const {},
}) {
  final frequent = [
    for (final entry in catalog.frequent(
      since: now.subtract(const Duration(days: 60)),
      excluding: hidden,
    ))
      entry.name,
  ];
  // Убранное не показывается нигде: ни в частом, ни в своём разделе.
  final shown = {...hidden, for (final name in frequent) shoppingNameKey(name)};
  return [
    (
      id: shoppingFrequentSectionId,
      title: strings.shoppingFrequent,
      items: frequent
    ),
    for (final section in strings.shoppingStarterCatalog)
      (
        id: section.id,
        title: section.title,
        items: [
          for (final name in [...section.items, ...catalog.namesIn(section.id)])
            if (shown.add(shoppingNameKey(name))) name,
        ],
      ),
  ];
}
