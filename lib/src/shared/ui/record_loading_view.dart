import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Что показать вместо редактора, пока записи нет, — или null, если его уже
/// можно строить.
///
/// Открытая с карточки запись под рукой ([found]): хранилище не ждут, и листок
/// переворачивается сразу заполненным. У новой записи [load] пустой.
Widget? recordLoadingView(
  BuildContext context, {
  required AsyncValue<void>? load,
  required bool found,
}) {
  if (load == null || found) return null;
  if (load.isLoading) {
    return const Scaffold(
      body: WarmGradientBackground(
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }
  if (load.hasError) {
    return Scaffold(
      body: WarmGradientBackground(
        child: Center(child: Text(AppStrings.of(context).loadFailed)),
      ),
    );
  }
  return null;
}
