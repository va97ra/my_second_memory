import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme_data_provider.dart';
import '../../../../navigation/page_navigation.dart';
import 'theme_style_label.dart';

/// Маленькая страница в этой теме: её кожа, карточки и выбранные цвета.
/// Нажатие открывает карточку темы, где её включают и перекрашивают.
class SettingsThemeTile extends ConsumerWidget {
  const SettingsThemeTile({
    super.key,
    required this.style,
    required this.selected,
    required this.isRu,
  });

  static const _shape = BorderRadius.all(Radius.circular(8));

  final AppThemeStyle style;
  final bool selected;
  final bool isRu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final outer = Theme.of(context).colorScheme;
    final theme = ref.watch(appThemeDataProvider(style));
    return Semantics(
      selected: selected,
      child: NotebookPressable(
        key: ValueKey('settings_theme_${style.name}'),
        onTap: () => context.openPage('/settings/theme/${style.name}'),
        child: Container(
          foregroundDecoration: BoxDecoration(
            borderRadius: _shape,
            border: Border.all(
              color: selected ? outer.primary : outer.outline,
              width: 2,
            ),
          ),
          child: ClipRRect(
            borderRadius: _shape,
            child: Theme(
              data: theme,
              child: NotebookPaperFill(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Builder(builder: _page),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _page(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppThemeColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 5,
          children: [
            for (final role in const [
              AppColorRole.event,
              AppColorRole.task,
              AppColorRole.note,
            ])
              Expanded(child: _card(context, colors[role])),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          spacing: 4,
          children: [
            Expanded(
              child: Text(
                themeStyleLabel(style, isRu: isRu),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final role in const [
              AppColorRole.accent,
              AppColorRole.today,
              AppColorRole.note,
            ])
              DecoratedBox(
                decoration:
                    BoxDecoration(color: colors[role], shape: BoxShape.circle),
                child: const SizedBox.square(dimension: 10),
              ),
          ],
        ),
      ],
    );
  }

  Widget _card(BuildContext context, Color strip) => ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(3)),
        child: ColoredBox(
          color: paperColorOf(context),
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: 1,
            child: SizedBox(
              height: 30,
              child: Align(
                alignment: Alignment.topCenter,
                child: ColoredBox(
                  color: strip,
                  child: const SizedBox(height: 6, width: double.infinity),
                ),
              ),
            ),
          ),
        ),
      );
}
