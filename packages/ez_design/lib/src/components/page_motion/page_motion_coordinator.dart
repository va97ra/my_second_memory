import 'package:flutter/material.dart';

/// Кто сейчас двигает страницу.
///
/// Движение одно на всё приложение: два одновременных сняли бы снимки друг
/// друга и показали бы страницу, которой нет.
class PageMotionCoordinator extends ChangeNotifier {
  Object? _owner;
  VoidCallback? _cut;

  bool get isBusy => _owner != null;

  /// Занимает экран, если он свободен. [onCut] заканчивает движение сразу:
  /// его зовёт [takeOver].
  bool tryAcquire(Object owner, {VoidCallback? onCut}) {
    if (_owner != null) return false;
    _owner = owner;
    _cut = onCut;
    notifyListeners();
    return true;
  }

  /// Занимает экран, даже если что-то ещё движется: человек уже нажал дальше,
  /// и терять его нажатие нельзя.
  void takeOver(Object owner, {VoidCallback? onCut}) {
    _cut?.call();
    _owner = null;
    tryAcquire(owner, onCut: onCut);
  }

  void release(Object owner) {
    if (!identical(_owner, owner)) return;
    _owner = null;
    _cut = null;
    notifyListeners();
  }
}

class PageMotionCoordinatorScope
    extends InheritedNotifier<PageMotionCoordinator> {
  const PageMotionCoordinatorScope({
    required PageMotionCoordinator coordinator,
    required super.child,
    super.key,
  }) : super(notifier: coordinator);

  /// Без подписки: страница спрашивает его в начале движения, а
  /// перестраиваться от чужого ей незачем.
  static PageMotionCoordinator? maybeOf(BuildContext context) => context
      .getInheritedWidgetOfExactType<PageMotionCoordinatorScope>()
      ?.notifier;
}
