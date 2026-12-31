import 'package:flutter/material.dart';

/// Блок страницы всплывает на место, когда страницу открыли. Соседние блоки
/// идут друг за другом по [order].
///
/// Играет один раз, пока страница жива: при листании месяцев и дней блоки
/// стоят, движется лист.
class Appear extends StatefulWidget {
  const Appear({required this.child, this.order = 0, super.key});

  final int order;
  final Widget child;

  @override
  State<Appear> createState() => _AppearState();
}

class _AppearState extends State<Appear> with SingleTickerProviderStateMixin {
  static const _rise = 14.0;
  static const _length = Duration(milliseconds: 290);
  static const _step = Duration(milliseconds: 40);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _length + _step * widget.order,
  );
  late final Animation<double> _shown = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      (_step * widget.order).inMicroseconds /
          _controller.duration!.inMicroseconds,
      1,
      curve: Curves.easeOutCubic,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.status != AnimationStatus.dismissed) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _shown,
        child: AnimatedBuilder(
          animation: _shown,
          child: widget.child,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, _rise * (1 - _shown.value)),
            child: child,
          ),
        ),
      );
}
