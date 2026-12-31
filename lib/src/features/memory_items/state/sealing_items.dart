import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Дела, на которые прямо сейчас ставят печать.
///
/// Запись уже сохранена выполненной, а листок ждёт на своём месте, пока печать
/// не уйдёт: иначе он уехал бы к выполненным прямо из-под неё.
final sealingItemsProvider = NotifierProvider<SealingItems, Set<String>>(
  SealingItems.new,
);

class SealingItems extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void hold(String id) => state = {...state, id};

  void release(String id) {
    if (!ref.mounted || !state.contains(id)) return;
    state = {...state}..remove(id);
  }
}
