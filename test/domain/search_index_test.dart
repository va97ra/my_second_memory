import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final date = DateTime(2026, 12, 30);
  SearchRecord note(String id, String body, {List<String> tags = const []}) =>
      SearchRecord.memory(MemoryItem(
        id: id,
        type: MemoryType.note,
        title: 'Заметка',
        body: body,
        tags: tags,
        isUndated: true,
        memoryDate: date,
        createdAt: date,
        updatedAt: date,
      ));

  SearchRecord operation(String id, String text, String amount,
          {String currency = 'RUB', bool income = false, DateTime? day}) =>
      SearchRecord.finance(FinanceEntry(
        id: id,
        kind: income ? FinanceEntryKind.income : FinanceEntryKind.expense,
        amount: amount,
        currencyCode: currency,
        category: 'Жильё',
        description: text,
        occurredOn: day ?? date,
        createdAt: date,
        updatedAt: date,
      ));

  test('Тег ограничен словом, произвольная пунктуация и Unicode не мешают', () {
    expect(
        Hashtags.inText('«#Счёт», #счет. (#январь-2026), #Дом_2! #café #旅行'), {
      'счет',
      'январь-2026',
      'дом_2',
      'café',
      '旅行',
    });
    expect(Hashtags.inText('https://example.com/#title x#tag ##нет # -#'),
        isEmpty);
    expect(Hashtags.nameOf('#море'), 'море');
    expect(Hashtags.nameOf('в два слова'), isNull);
  });

  test('Старая метка и оформленный текст доступны без миграции и разметки', () {
    final index = SearchIndex([
      note('one', '${StyledText.marker}<f b="1">#Мой</f> счёт',
          tags: ['Мой', 'дом']),
      note('two', '#домик #МОЙ #мой'),
    ]);
    expect(index.find('счет #ДОМ').single.id, 'one');
    expect(index.find('#дом').single.text.detail, isNot(contains('<f')));
    expect(index.find('дом'), hasLength(2));
    expect(index.find('#до'), isEmpty);
    expect(index.suggest('#до').map((e) => e.name), ['дом', 'домик']);
    expect(index.suggest('мой').single.count, 2);
    expect(index.find('#мой #дом').single.id, 'one');
    expect(index.find('   '), isEmpty);
    expect(index.find('#'), isEmpty);
  });

  test('Суммы по тегу из категории и комментария не смешивают валюты и месяцы',
      () {
    final index = SearchIndex([
      operation('a', '#свет #СВЕТ', '0.1'),
      operation('b', '#свет', '0.2'),
      operation('c', '#свет', '5', income: true),
      operation('d', '#свет', '20', currency: 'EUR'),
      operation('e', '#свет', '200', day: DateTime(2025, 12, 31)),
      operation('f', '#светлый', '20000'),
    ]);
    List<SearchMonthTotal> monthsOf(String query) => searchMonthlyTotals(
        index.find(query).map((record) => record.operation!));

    final months = monthsOf('#свет');
    expect(months, hasLength(3));
    expect(months.first.currency, 'EUR');
    expect(months.first.summary.balance.toString(), '-20');
    expect(months.last.month, DateTime(2025, 12));
    expect(months.last.entries.single.id, 'e');
    final rub = months[1];
    expect(rub.currency, 'RUB');
    expect(rub.entries.map((entry) => entry.id), ['a', 'b', 'c']);
    expect(rub.summary.income.toString(), '5');
    expect(rub.summary.expense.toString(), '0.3');
    expect(rub.summary.balance.toString(), '4.7');
    expect(index.find('ЖИЛЬЕ #свет'), hasLength(5));
    expect(index.find('жильё'), hasLength(6));
  });

  test('У аккаунта доступно только название', () {
    final index = SearchIndex([
      SearchRecord.account(AccountItem(
          id: 'a',
          serviceName: 'Почта',
          login: 'скрытый',
          password: '#тайна',
          note: 'код',
          website: 'адрес',
          email: 'личное',
          createdAt: date,
          updatedAt: date)),
    ]);
    expect(index.find('почта').single.id, 'a');
    for (final query in ['скрытый', '#тайна', 'код', 'адрес', 'личное']) {
      expect(index.find(query), isEmpty);
    }
    expect(index.tags, isEmpty);
  });

  test('Покупки ищутся по товарам и своему отделу, ключ готового не виден', () {
    final index = SearchIndex([
      SearchRecord.shopping(ShoppingList(
          id: 's',
          title: 'Гости',
          items: [
            ShoppingItem(
                id: 'x', name: 'Хлеб #еда', section: 'bakery', createdAt: date),
            ShoppingItem(
                id: 'y',
                name: 'Кран',
                section: OwnShoppingSection.idOf('Сантехника'),
                createdAt: date),
          ],
          createdAt: date,
          updatedAt: date)),
    ]);
    expect(index.tags.single.name, 'еда');
    expect(index.find('гости хлеб').single.section, SearchSection.shopping);
    expect(index.find('сантехника'), hasLength(1));
    expect(index.find('bakery'), isEmpty);
    expect(index.find('own'), isEmpty);
  });

  test('Подсветка объединяет пересечения и не подсвечивает похожий тег', () {
    final matches =
        MemorySearch('счет счётчик #дом').highlights('Счётчик #домик #ДОМ');
    expect(matches, [(start: 0, end: 7), (start: 15, end: 19)]);
  });

  test(
      'Обрезанный автозаголовок не создаёт отдельный тег, собственный остаётся',
      () {
    final body = '${'а' * 40} #коммуналка за декабрь';
    final item = MemoryItem(
        id: 'first',
        type: MemoryType.note,
        title: memoryTitleFromRecord(body, MemoryType.note, 'ru'),
        body: body,
        memoryDate: date,
        createdAt: date,
        updatedAt: date);
    final index = SearchIndex([
      SearchRecord.memory(item),
      SearchRecord.memory(item.copyWith(id: 'second', title: 'Отдельный #дом')),
    ]);
    expect(
        index.tags, [(name: 'коммуналка', count: 2), (name: 'дом', count: 1)]);
    expect(index.find('#коммун'), isEmpty);
    expect(index.find('#дом декабрь').single.id, 'second');
  });

  test('Длинный текст даёт короткий отрывок с целым словом и эмодзи', () {
    final query = MemorySearch('#газ');
    final text = '${'🚗' * 100} #газ ${'дальше ' * 4000}';
    final excerpt = query.excerpt(text);
    expect(excerpt.length, lessThan(180));
    expect(excerpt, contains('#газ'));
    expect(excerpt.runes, isNot(contains(0xfffd)));
    expect(query.highlights(excerpt), hasLength(1));
  });
}
