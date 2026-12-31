import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/state/clock_provider.dart';

/// Часы в строке над экраном.
class WindowsPhoneClock extends ConsumerWidget {
  const WindowsPhoneClock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(minuteProvider);
    return Text(
      '${now.hour}:${now.minute.toString().padLeft(2, '0')}',
      // Часы нарисованы на корпусе и вместе с текстом приложения не растут.
      textScaler: TextScaler.noScaling,
      style: Theme.of(context).textTheme.titleMedium!.copyWith(
            fontSize: 17,
            height: 1,
            fontWeight: FontWeight.w700,
          ),
    );
  }
}
