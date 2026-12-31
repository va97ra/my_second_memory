import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Квадратик в углу листка: пустой у записи в работе, с зелёной галочкой
/// у выполненной. Рисуется мелко, а нажимается с запасом вокруг.
class MemoryStickerDoneBox extends StatelessWidget {
  const MemoryStickerDoneBox({
    super.key,
    required this.isDone,
    required this.onToggle,
  });

  static const boxSize = 20.0;
  static const _touchSize = 44.0;

  /// Галочка крупнее квадратика: её должно быть видно с одного взгляда.
  static const _tickSize = 23.0;
  static const _edgeInset = 6.0;

  final bool isDone;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    // Галочка стоит на чистой бумаге: на сером листке зелёный тускнеет.
    final paper = paperColorOf(context);
    final edge = isDone
        ? legibleOn(AppPalette.success, paper, ratio: 3.2)
        : Theme.of(context).colorScheme.onSurfaceVariant;

    return Semantics(
      button: true,
      checked: isDone,
      label: isDone ? strings.markActive : strings.markDone,
      excludeSemantics: true,
      child: NotebookPressable(
        onTap: onToggle,
        keyboard: true,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox.square(
          dimension: _touchSize,
          child: Padding(
            padding: const EdgeInsets.all(_edgeInset),
            child: Align(
              alignment: Alignment.bottomRight,
              child: Container(
                width: boxSize,
                height: boxSize,
                decoration: BoxDecoration(
                  color: isDone ? paper : null,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: edge, width: 1.4),
                ),
                child: isDone
                    ? OverflowBox(
                        maxWidth: _tickSize,
                        maxHeight: _tickSize,
                        child: Icon(
                          Icons.check_rounded,
                          size: _tickSize,
                          color: edge,
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
