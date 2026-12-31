import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

import 'finance_category_colors.dart';

/// На что ушёл месяц одной полосой: чем шире кусок, тем крупнее категория.
class FinanceCategoryBar extends StatelessWidget {
  const FinanceCategoryBar({required this.categories, super.key});

  static const _height = 12.0;
  static const _gap = 3.0;

  /// Тоньше кусок не виден вовсе.
  static const _thinnest = 0.012;

  final List<FinanceCategoryTotal> categories;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          builder: (context, grown, child) => Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            child: FractionallySizedBox(widthFactor: grown, child: child),
          ),
          child: SizedBox(
            height: _height,
            child: Row(
              spacing: _gap,
              children: [
                for (final (index, category) in categories.indexed)
                  Expanded(
                    flex: (category.share.clamp(_thinnest, 1.0) * 1000).round(),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: financeCategoryColor(index),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}
