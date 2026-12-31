import 'package:ez_core/ez_core.dart';
import 'package:flutter/material.dart';

/// После записи карточка может исчезнуть с экрана. Сообщение об отказе
/// передаётся через ближайший ScaffoldMessenger, пока он ещё доступен.
Future<bool> saveWithFeedback(BuildContext context, Future<void> save) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = AppStrings.of(context).saveFailed;
  try {
    await save;
    return true;
  } catch (_) {
    if (messenger.mounted) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
    return false;
  }
}
