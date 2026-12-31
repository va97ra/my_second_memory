import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Одна операция настроек, от первого диалога до результата. Панели
/// находятся выше Navigator, поэтому их не перекрывает барьер диалога.
/// Сам дневник запирается отдельно, только на время чтения или записи.
final settingsTaskProvider =
    NotifierProvider<SettingsTask, bool>(SettingsTask.new);

class SettingsTask extends Notifier<bool> {
  @override
  bool build() => false;

  Future<void> run(Future<void> Function() task) async {
    if (state) return;
    state = true;
    try {
      await task();
    } finally {
      if (ref.mounted) state = false;
    }
  }
}
