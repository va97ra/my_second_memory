import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import '../../../../shared/ui/keycap_picker_sheet.dart';
import '../../../../shared/ui/keycap_select.dart';
import 'shopping_catalog_sections.dart';
import 'shopping_field_line.dart';

/// Какой отдел выбран: готовый либо новый, который ещё только пишут.
class ShoppingSectionChoice extends ChangeNotifier {
  ShoppingSectionChoice({required this.sections, required String id})
      : _picked = id;

  final List<ShoppingSection> sections;

  /// Название нового отдела.
  final title = TextEditingController();
  String? _picked;

  /// Готовый отдел; `null` — человек пишет свой.
  String? get picked => _picked;
  set picked(String? id) {
    if (id == _picked) return;
    _picked = id;
    notifyListeners();
  }

  /// Ключ отдела для товара. Название, которое уже есть, второго отдела не
  /// заводит; `null` — отдел ещё не назван.
  String? get id {
    if (_picked != null) return _picked;
    final key = shoppingNameKey(title.text);
    if (key.isEmpty) return null;
    for (final section in sections) {
      if (shoppingNameKey(section.title) == key) return section.id;
    }
    return OwnShoppingSection.idOf(title.text);
  }

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }
}

/// Отдел нового товара. Последней строкой в списке стоит «Новый отдел»: под
/// ним открывается поле для названия.
class ShoppingSectionPicker extends StatelessWidget {
  const ShoppingSectionPicker({
    super.key,
    required this.choice,
    required this.onDone,
  });

  final ShoppingSectionChoice choice;
  final VoidCallback onDone;

  static const _newSection = '';

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final line = shoppingFieldLine(context);
    return ListenableBuilder(
      listenable: choice,
      builder: (context, _) => Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          KeycapSelect(
            key: const ValueKey('shopping_new_section'),
            label: strings.shoppingShelfSection,
            selected: choice.picked ?? _newSection,
            options: [
              for (final section in choice.sections)
                KeycapOption(section.id, section.title),
              KeycapOption(
                _newSection,
                strings.shoppingNewSection,
                icon: Icons.add_rounded,
              ),
            ],
            onSelected: (id) => choice.picked = id == _newSection ? null : id,
          ),
          if (choice.picked == null)
            TextField(
              key: const ValueKey('shopping_new_section_title'),
              controller: choice.title,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => onDone(),
              decoration: line.copyWith(
                labelText: strings.shoppingSectionTitle,
                hintText: strings.shoppingSectionExample,
              ),
            ),
        ],
      ),
    );
  }
}
