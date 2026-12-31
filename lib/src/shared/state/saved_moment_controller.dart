import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'optional_preference.dart';

/// Когда что-то случилось в последний раз, и помнит это между запусками.
/// `null` — ещё не случалось или пока не прочитано.
class SavedMomentController extends Notifier<DateTime?> {
  SavedMomentController({required this.storageKey});

  final String storageKey;

  /// Записали раньше, чем прочитали старое: старое уже не нужно.
  bool _written = false;

  @override
  DateTime? build() {
    _load();
    return null;
  }

  Future<void> _load() async {
    final stored = (await SharedPreferences.getInstance())
        .optionalSetting<String>(storageKey);
    if (stored == null || _written || !ref.mounted) return;
    state = DateTime.tryParse(stored);
  }

  Future<void> save(DateTime moment) async {
    _written = true;
    state = moment;
    await (await SharedPreferences.getInstance())
        .setString(storageKey, moment.toIso8601String());
  }

  Future<void> clear() async {
    _written = true;
    state = null;
    await (await SharedPreferences.getInstance()).remove(storageKey);
  }
}

NotifierProvider<SavedMomentController, DateTime?> savedMomentProvider(
  String storageKey,
) =>
    NotifierProvider<SavedMomentController, DateTime?>(
      () => SavedMomentController(storageKey: storageKey),
    );
