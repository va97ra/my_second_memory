import 'package:flutter/widgets.dart';

/// Содержимое прокрутки, которому надо знать свою ширину.
///
/// `SliverLayoutBuilder` зовёт сборку при любой перемене ограничений, а
/// прокрутка меняет их каждый кадр, и всё видимое собиралось бы заново. Здесь
/// его собирают, только когда сменилась ширина или пришли новые данные.
class SliverWidthBuilder extends StatefulWidget {
  const SliverWidthBuilder({required this.builder, super.key});

  final Widget Function(double width) builder;

  @override
  State<SliverWidthBuilder> createState() => _SliverWidthBuilderState();
}

class _SliverWidthBuilderState extends State<SliverWidthBuilder> {
  Widget? _built;
  double? _width;

  @override
  Widget build(BuildContext context) {
    _built = null;
    return SliverLayoutBuilder(
      builder: (_, constraints) {
        final width = constraints.crossAxisExtent;
        if (_built == null || width != _width) {
          _width = width;
          _built = widget.builder(width);
        }
        return _built!;
      },
    );
  }
}
