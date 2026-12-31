import 'package:ez_core/ez_core.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/shopping/state/shopping_hidden_templates_controller.dart';
import 'package:ezhednevnik_v2/src/features/shopping/ui/widgets/shopping_catalog_sections.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/provider_test_support.dart';

final _strings = AppStrings(const Locale('ru'));
final _day = DateTime(2026, 11, 20);

ShoppingCatalog _history() => ShoppingCatalog.fromHistory([
      ShoppingList(
        id: 'own',
        items: [
          ShoppingItem(
            id: 'r',
            name: 'Ряженка',
            section: 'dairy',
            bought: true,
            createdAt: _day,
          ),
        ],
        createdAt: _day,
        updatedAt: _day,
      ),
    ]);

List<String> _dairy({Set<String> hidden = const {}}) => shoppingCatalogSections(
      _strings,
      catalog: _history(),
      now: _day,
      hidden: hidden,
    ).singleWhere((section) => section.id == 'dairy').items;

void main() {
  test('a removed template leaves its section, starter or own', () {
    expect(_dairy(), contains('Кефир'));

    final shown = _dairy(hidden: {'кефир', 'ряженка'});

    expect(shown, isNot(contains('Кефир')));
    expect(shown, isNot(contains('Ряженка')));
    expect(shown, contains('Молоко'));
  });

  test('a removed template is not offered as frequent either', () {
    final sections = shoppingCatalogSections(
      _strings,
      catalog: _history(),
      now: _day,
      hidden: {'ряженка'},
    );

    // Пустой отдел на полке не стоит.
    expect(sections.map((section) => section.id),
        isNot(contains(shoppingFrequentSectionId)));
  });

  test('hiding is kept and typing the name again brings it back', () async {
    SharedPreferences.setMockInitialValues({});
    final container = testContainer(overrides: [
      shoppingHiddenTemplateRepositoryProvider.overrideWithValue(
        const LocalShoppingHiddenTemplateRepository(),
      ),
    ]);
    final controller =
        container.read(shoppingHiddenTemplatesControllerProvider.notifier);
    await controller.load();

    await controller.hide('Кефир');
    await controller.hide('кефир ');
    expect(container.read(shoppingHiddenTemplateKeysProvider), {'кефир'});
    expect(
      await const LocalShoppingHiddenTemplateRepository().loadHidden(),
      hasLength(1),
    );

    await controller.unhide('КЕФИР');
    expect(container.read(shoppingHiddenTemplateKeysProvider), isEmpty);
  });
}
