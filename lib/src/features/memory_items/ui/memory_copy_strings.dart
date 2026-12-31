import 'package:ez_core/ez_core.dart';

extension MemoryCopyStrings on AppStrings {
  String get duplicateToDates =>
      isRu ? 'Дублировать на даты' : 'Duplicate to dates';

  String createCopies(int count) =>
      isRu ? 'Создать копии ($count)' : 'Create copies ($count)';

  String get originalDate => isRu ? 'Дата оригинала' : 'Original date';

  String get copyFailed => isRu
      ? 'Не удалось сохранить копии. Попробуйте ещё раз.'
      : 'Could not save copies. Please try again.';

  String get copySourceChanged => isRu
      ? 'Исходная запись изменилась. Откройте её заново.'
      : 'The original record changed. Reopen it to make copies.';

  String copiesCreated(int count) =>
      isRu ? 'Создано копий: $count' : 'Copies created: $count';
}
