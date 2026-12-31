import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'local_diary_operations.dart';

/// Не размонтируем навигатор во время записи. Закрываем и боковые панели,
/// и клавиатурный фокус, чтобы в дневник не попала правка между разделами.
class DiaryOperationGuard extends ConsumerWidget {
  const DiaryOperationGuard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(localDiaryOperationsProvider);
    return Stack(fit: StackFit.expand, children: [
      ExcludeFocus(excluding: busy, child: child),
      if (busy) ...[
        ModalBarrier(
            dismissible: false,
            color: Theme.of(context).colorScheme.scrim.withValues(alpha: .24)),
        Center(
            child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: CircularProgressIndicator(
                semanticsLabel: AppStrings.of(context).saving),
          ),
        )),
      ],
    ]);
  }
}
