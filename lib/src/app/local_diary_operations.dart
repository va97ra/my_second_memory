import 'package:ez_core/ez_core.dart';
import 'package:ez_data/ez_data.dart' show ErrorArea;
import '../shared/state/error_journal_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Одна очередь на дневник. Синхронизация может идти в фоне, а замена
/// данных и создание снимка на время закрывают интерфейс для новых правок.
final localDiaryOperationsProvider =
    NotifierProvider<LocalDiaryOperations, bool>(LocalDiaryOperations.new);

class LocalDiaryOperations extends Notifier<bool> {
  final _operations = SequentialTaskQueue();
  final _writes = SequentialTaskQueue();

  @override
  bool build() => false;

  /// Повторный вход не должен увидеть середину восстановления.
  Future<void> get replacementComplete =>
      state ? _operations.idle : Future<void>.value();

  Future<void> synchronize(Future<void> Function() run) => _operations.add(run);

  Future<T> exclusive<T>(Future<T> Function() operation) async {
    if (state) throw StateError('Diary operation in progress');
    state = true;
    try {
      // Синхронизация сама пишет через контроллеры. Сначала дожидаемся
      // её завершения, затем предыдущих правок, иначе получим взаимное
      // ожидание или копию без последней сохранённой записи.
      return await _operations.add(() => _writes.add(() {
            if (!ref.mounted) throw StateError('Diary closed');
            return operation();
          }));
    } finally {
      if (ref.mounted) state = false;
    }
  }
}

/// Сеанс привязан к конкретной сборке контроллера. После замены хранилища
/// Notifier остаётся прежним, но его Ref уже другой.
extension DiaryWrite on Ref {
  /// Вызов начинается до первого await, пока Ref ещё принадлежит тому
  /// же дневнику. Если за время чтения дневник заменён, менять его нельзя.
  Future<T> inSameDiary<T>(Future<T> pending) async {
    final value = await pending;
    _checkDiary();
    return value;
  }

  void _checkDiary() {
    if (!mounted) throw StateError('Diary storage changed');
  }

  /// Восстановление выполняется в той же очереди. Следующая правка должна
  /// увидеть то, что успело сохраниться, даже при частичном отказе.
  Future<T> writeDiary<T>(
    Future<T> Function() save, {
    Future<void> Function()? recover,
  }) {
    final diary = read(localDiaryOperationsProvider.notifier);
    return diary._writes.add(() async {
      _checkDiary();
      try {
        return await (read(errorJournalProvider)
                ?.observe(ErrorArea.save, save) ??
            save());
      } catch (_) {
        if (mounted && recover != null) {
          try {
            await recover();
          } catch (_) {
            if (mounted) invalidateSelf();
          }
        }
        rethrow;
      }
    });
  }

  /// Рассчитываем правку по последнему подтверждённому состоянию, уже в
  /// очереди. Снимок на экране и для синхронизации меняется после записи.
  Future<void> commitDiary<T>({
    required T Function() change,
    required Future<void> Function(T next) save,
    required Future<T> Function() reload,
    required void Function(T saved) publish,
    void Function()? onSaved,
  }) =>
      writeDiary(() async {
        final next = change();
        await save(next);
        if (!mounted) return;
        publish(next);
        onSaved?.call();
      }, recover: () async {
        final saved = await reload();
        if (mounted) publish(saved);
      });
}
