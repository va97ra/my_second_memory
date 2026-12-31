import 'dart:async';

import 'package:flutter/widgets.dart';

/// Когда палец на вещи её нажал, а когда отпустил. Один ответ на всё
/// приложение: по нему и звук, и толчок, и сжатие.
///
/// Палец узнаётся сразу, а не из спора жестов: в прокрутке Flutter сообщает о
/// нажатии только через 100 мс, и звук слышно с опозданием.
class FingerPress extends StatefulWidget {
  const FingerPress({
    required this.child,
    this.onPress,
    this.onRelease,
    this.onCancel,
    this.enabled = true,
    this.claims = true,
    this.instant = false,
    super.key,
  });

  /// Нажали. Быстрый тап тоже: тогда сразу следом придёт [onRelease].
  final VoidCallback? onPress;

  /// Отпустили там же, где нажали.
  final VoidCallback? onRelease;

  /// Нажатую вещь отпустили, потому что её листают.
  final VoidCallback? onCancel;

  /// Погашенная вещь на палец не отвечает и достаётся тому, что под ней.
  final bool enabled;

  /// Забирает ли вещь нажатие себе. Кнопка на листке забирает, и листок под
  /// ней стоит, а сам листок отдаёт нажатие тому, на чём он висит.
  final bool claims;

  /// Клавиша отвечает в миг касания. Остальное ждёт [_holdOff]: по листку или
  /// строке часто начинают листать.
  final bool instant;
  final Widget child;

  @override
  State<FingerPress> createState() => _FingerPressState();
}

class _FingerPressState extends State<FingerPress> {
  /// Палец ушёл дальше этого — значит, листают, а не нажимают.
  static const _swipeSlop = 18.0;

  /// Столько палец сдвигается и сам, пока нажимает на одном месте.
  static const _tremble = 4.0;

  /// Столько палец лежит, прежде чем вещь ответит: за это время видно, листают
  /// её или нажимают.
  static const _holdOff = Duration(milliseconds: 40);

  /// Касание, которое уже досталось какой-то вещи. О пальце сообщают от самой
  /// глубокой вещи к внешней, поэтому забирает его самая глубокая.
  static int? _claimedPointer;

  /// Касание, за которым следит эта вещь. Снято — значит, листают, и
  /// отпускание пальца к ней уже не относится.
  int? _pointer;
  bool _pressed = false;
  Offset _downAt = Offset.zero;
  double _drift = 0;
  Timer? _holdOffTimer;

  @override
  void dispose() {
    _holdOffTimer?.cancel();
    super.dispose();
  }

  void _down(PointerDownEvent event) {
    if (!mounted || !widget.enabled) return;
    if (_claimedPointer == event.pointer) return;
    if (widget.claims) _claimedPointer = event.pointer;
    _pointer = event.pointer;
    _downAt = event.position;
    _drift = 0;
    if (!widget.instant || _scrolls) {
      _holdOffTimer = Timer(_holdOff, () {
        // Палец уже поехал: ответ подождёт, пока станет ясно куда.
        if (_drift <= _tremble) _press();
      });
    } else {
      _press();
    }
  }

  void _move(PointerMoveEvent event) {
    if (!mounted || event.pointer != _pointer) return;
    _drift = (event.position - _downAt).distance;
    if (_drift > _swipeSlop) _cancel();
  }

  void _up(PointerUpEvent event) {
    if (!mounted || event.pointer != _pointer) return;
    _press();
    _leave(widget.onRelease);
  }

  void _pointerCancel(PointerCancelEvent event) {
    if (mounted && event.pointer == _pointer) _cancel();
  }

  void _press() {
    _holdOffTimer?.cancel();
    if (_pressed) return;
    _pressed = true;
    widget.onPress?.call();
  }

  void _cancel() => _leave(_pressed ? widget.onCancel : null);

  void _leave(VoidCallback? tell) {
    _holdOffTimer?.cancel();
    _pointer = null;
    _pressed = false;
    tell?.call();
  }

  /// Лежит ли вещь на странице, которую можно листать: там ждут и клавиши.
  bool get _scrolls {
    final position = Scrollable.maybeOf(context)?.position;
    return position != null &&
        (!position.hasContentDimensions ||
            position.maxScrollExtent > position.minScrollExtent);
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _up,
        onPointerCancel: _pointerCancel,
        child: widget.child,
      );
}
