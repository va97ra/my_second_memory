import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Клавиша в карточке остатка: значок и подпись под ним, как на панелях.
class FinanceCardKey extends StatelessWidget {
  const FinanceCardKey({
    required this.icon,
    required this.label,
    required this.onTap,
    this.mark,
    super.key,
  });

  /// Столько места клавише нужно при обычном размере текста.
  static const width = 66.0;

  /// Высота одна у всех клавиш карточки, с полоской и без.
  static double heightAt(double scale) => 43 + 16 * scale;

  final Widget icon;
  final String label;
  final VoidCallback? onTap;

  /// Полоска под подписью: как идут дела, видно без нажатия.
  final Widget? mark;

  @override
  Widget build(BuildContext context) {
    final (:face, :ink) =
        SectionScope.of(context).keyColors(context, lit: false);
    return KeycapButton(
      face: face,
      keyboard: true,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
        child: IconTheme.merge(
          data: IconThemeData(size: 20, color: ink),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 2,
            children: [
              icon,
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: ink,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              if (mark case final mark?) mark,
            ],
          ),
        ),
      ),
    );
  }
}
