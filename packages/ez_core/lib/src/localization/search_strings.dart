import 'app_strings.dart';

extension SearchStrings on AppStrings {
  /// Подсказка страницы, пока открыта её лупа.
  String get searchPageHint => isRu
      ? 'Поиск идёт только на этой странице, слова можно набирать в любом '
          'порядке. Впишите в запись тег, например #дача, и он появится под '
          'строкой поиска.'
      : 'Search covers this page only, and words can go in any order. Add a '
          'tag such as #garden to a record and it will show up below the '
          'search line.';
  String get financeSearchHint =>
      isRu ? 'Поиск по операциям' : 'Search transactions';
  String get financeSearchPageHint => isRu
      ? 'Поиск идёт по категориям и комментариям за всё время. Впишите в '
          'комментарий тег, например #коммуналка, и по нему увидите итог '
          'каждого месяца.'
      : 'Search covers categories and comments of all time. Add a tag such as '
          '#utilities to a comment to see the total of every month.';

  /// Итог найденных операций: остатка с прошлых месяцев в нём нет.
  String get searchNet => isRu ? 'Итого' : 'Net';
  String get noResultsHint => isRu
      ? 'Попробуйте другое слово или часть слова'
      : 'Try another word or part of a word';
  String get foundElsewhere =>
      isRu ? 'Есть в других местах' : 'Found elsewhere';
  String get searchUnavailable => isRu ? 'Недоступно' : 'Unavailable';
}
