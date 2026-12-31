import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/shopping_hidden_templates_controller.dart';
import '../../state/shopping_picks_controller.dart';
import '../../state/shopping_selectors.dart';
import 'shopping_catalog_sections.dart';
import 'shopping_new_good_dialog.dart';
import 'shopping_shelf_goods.dart';
import 'shopping_shelf_header.dart';
import 'shopping_shelf_sections.dart';

/// Полка с товарами, как в магазине: выбрал отдел, отметил, сколько чего, и
/// одной кнопкой положил всё в корзину.
class ShoppingShelf extends ConsumerStatefulWidget {
  const ShoppingShelf({
    super.key,
    required this.listId,
    required this.onPut,
    required this.onRemoveTemplate,
  });

  final String listId;

  /// Положить выбранное в закупку.
  final Future<void> Function() onPut;
  final ValueChanged<String> onRemoveTemplate;

  @override
  ConsumerState<ShoppingShelf> createState() => _ShoppingShelfState();
}

class _ShoppingShelfState extends ConsumerState<ShoppingShelf> {
  final _search = TextEditingController();
  String? _sectionId;
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _put() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.onPut();
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      PressFeedbackScope.of(context)?.press(PressFeel.done);
      Navigator.pop(context);
    } catch (_) {
      if (mounted) _failed = true;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addNew(List<ShoppingSection> sections, String current) async {
    final own = [
      for (final section in sections)
        if (section.id != shoppingFrequentSectionId) section,
    ];
    final good = await showDialog<ShoppingNewGood>(
      context: context,
      builder: (context) => ShoppingNewGoodDialog(
        name: _search.text.trim(),
        sections: own,
        section: current == shoppingFrequentSectionId ? own.last.id : current,
      ),
    );
    if (good == null || !mounted) return;
    ref
        .read(shoppingPicksProvider(widget.listId).notifier)
        .addNew(good.lines, section: good.section);
    // Новый товар сразу виден на своём месте.
    setState(() {
      _search.clear();
      _sectionId = good.section;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final picks = ref.watch(shoppingPicksProvider(widget.listId));
    final catalog = ref.watch(shoppingCatalogProvider);
    final hidden = ref.watch(shoppingHiddenTemplateKeysProvider);
    final sections = shoppingCatalogSections(
      strings,
      catalog: catalog,
      now: DateTime.now(),
      hidden: hidden,
      picks: picks,
    );
    final current = sections.firstWhere(
      (section) => section.id == _sectionId,
      // С одним-двумя частыми товарами полка выглядела бы пустой, а свой отдел
      // нужен не в каждый поход в магазин.
      orElse: () => sections.firstWhere(
        (section) => section.id == shoppingFrequentSectionId
            ? section.items.length > 3
            : OwnShoppingSection.titleOf(section.id) == null,
      ),
    );
    final query = _search.text.trim();
    final goods = query.isEmpty
        ? current.items
        : catalog.suggest(
            query,
            starter: [for (final section in sections) ...section.items],
            excluding: hidden,
            limit: 40,
          );
    void addNew() => _addNew(sections, current.id);

    return PopScope(
        canPop: !_saving,
        child: AbsorbPointer(
            absorbing: _saving,
            child: DecoratedBox(
              decoration: paperDecoration(
                context,
                radius: const BorderRadius.vertical(top: Radius.circular(8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ShoppingShelfHeader(
                    search: _search,
                    onSearch: () => setState(() {}),
                    onNew: addNew,
                  ),
                  if (query.isEmpty)
                    ShoppingShelfSections(
                      sections: sections,
                      current: current.id,
                      onChanged: (id) => setState(() => _sectionId = id),
                    ),
                  Expanded(
                    child: ShoppingShelfGoods(
                      // У каждого отдела своя прокрутка.
                      key: ValueKey(
                          'shopping_shelf_${query.isEmpty ? current.id : ''}'),
                      listId: widget.listId,
                      goods: goods,
                      query: query,
                      onNew: addNew,
                      onRemoveTemplate: widget.onRemoveTemplate,
                    ),
                  ),
                  if (_failed)
                    Semantics(
                        liveRegion: true,
                        child: Text(AppStrings.of(context).saveFailed,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error))),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      12,
                      8,
                      12,
                      12 +
                          MediaQuery.viewInsetsOf(context).bottom +
                          MediaQuery.paddingOf(context).bottom,
                    ),
                    child: FilledButton.icon(
                      key: const ValueKey('shopping_put'),
                      onPressed: _saving || picks.isEmpty ? null : _put,
                      icon: const Icon(Icons.shopping_cart_rounded),
                      label: Text(strings.shoppingPutInBasket(picks.length)),
                    ),
                  ),
                ],
              ),
            )));
  }
}
