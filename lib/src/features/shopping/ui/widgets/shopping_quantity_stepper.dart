import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Клавиши «− 2 +» у товара на полке. Пока он не выбран, видна одна «+».
class ShoppingQuantityStepper extends StatelessWidget {
  const ShoppingQuantityStepper({
    super.key,
    required this.quantity,
    required this.onMore,
    required this.onLess,
  });

  /// `null` — товар ещё не выбран.
  final String? quantity;
  final VoidCallback onMore;
  final VoidCallback onLess;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final quantity = this.quantity;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSize(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          alignment: AlignmentDirectional.centerEnd,
          child: quantity == null
              ? const SizedBox(height: notebookIconButtonSize)
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _key(
                      const ValueKey('shopping_less'),
                      Icons.remove_rounded,
                      strings.shoppingLess,
                      colors.surface,
                      onLess,
                    ),
                    SizedBox(
                      width: 60,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            quantity,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
        _key(
          const ValueKey('shopping_more'),
          Icons.add_rounded,
          strings.shoppingMore,
          quantity == null
              ? colors.surface
              : SectionScope.of(context).color(context),
          onMore,
        ),
      ],
    );
  }

  Widget _key(
    Key key,
    IconData icon,
    String label,
    Color face,
    VoidCallback onTap,
  ) =>
      Tooltip(
        message: label,
        child: KeycapButton(
          key: key,
          face: face,
          keyboard: true,
          onTap: onTap,
          child: SizedBox.square(
            dimension: notebookIconButtonSize,
            child: Icon(icon, size: 22, color: readableInkOn(face)),
          ),
        ),
      );
}
