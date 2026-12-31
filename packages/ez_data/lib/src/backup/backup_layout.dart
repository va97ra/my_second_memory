/// Границы форматов по версиям экспортёра. JSON 2 и потоковый ZIP 3
/// существовали и до повторов. Финансы появились в JSON 3 / ZIP 6,
/// расчёты в JSON 4 / ZIP 7. Покупки и лимиты добавлялись без смены номера.
void checkBackupSections(
  Map<String, Object?> payload, {
  required int version,
  required bool streaming,
}) {
  final finance = version >= (streaming ? 6 : 3);
  final tools = version >= (streaming ? 7 : 4);
  final recurring = streaming ? version >= 4 : finance;
  final budgets = payload.containsKey('financeBudgets');
  final hidden = payload.containsKey('shoppingHiddenTemplates');
  final requiredLists = [
    if (recurring) ...['recurrenceSeries', 'recurrenceExceptions'],
    if (finance) 'financeEntries',
    if (streaming) 'mediaEntries' else if (finance) 'mediaFiles',
    if (budgets || hidden) 'shoppingLists',
    if (budgets) 'shoppingHiddenTemplates',
  ];
  if (requiredLists.any((key) => payload[key] is! List) ||
      tools && payload['toolData'] is! Map) {
    throw const FormatException('Incomplete backup');
  }
  // Даже в старой копии присутствующий раздел с null — не пустой список.
  for (final key in [
    'shoppingLists',
    'shoppingHiddenTemplates',
    'financeBudgets',
    'financeEntries',
    'recurrenceSeries',
    'recurrenceExceptions'
  ]) {
    if (payload.containsKey(key) && payload[key] is! List) {
      throw const FormatException('Malformed backup section');
    }
  }
}
