/// Отдел, который человек завёл сам: «Сантехника», «Для дачи».
///
/// Записан он только в товаре, как и готовый: списка своих отделов нет, он
/// стал бы второй копией того, что уже лежит в закупках. Приставка отличает
/// имя, набранное человеком, от ключа готового отдела.
abstract final class OwnShoppingSection {
  static const _prefix = 'own:';

  static String idOf(String title) => '$_prefix${title.trim()}';

  /// Имя своего отдела; у готового его здесь нет.
  static String? titleOf(String? id) => id != null && id.startsWith(_prefix)
      ? id.substring(_prefix.length)
      : null;
}
