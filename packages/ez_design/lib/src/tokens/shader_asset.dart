import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Общая программа. Изменяемые параметры принадлежат каждой поверхности.
class ShaderAsset extends ChangeNotifier {
  ShaderAsset(this.asset);

  final String asset;
  ui.FragmentProgram? _program;
  Future<void>? _loading;

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      _program = await ui.FragmentProgram.fromAsset(asset);
      notifyListeners();
    } catch (_) {
      // Без шейдера вид проще, но приложение цело.
      _loading = null;
    }
  }
}

/// На Web отрисовка может завершиться после вызова drawRect. Общий экземпляр
/// в таком случае отдаёт всем кнопкам размер и цвет последней из них.
/// Программу загружаем один раз, а параметры храним до снятия виджета.
class ShaderBuilder extends StatefulWidget {
  const ShaderBuilder({
    required this.asset,
    required this.builder,
    super.key,
  });

  /// null, если этой поверхности сейчас не нужен эффект.
  final ShaderAsset? asset;
  final Widget Function(BuildContext, ui.FragmentShader?) builder;

  @override
  State<ShaderBuilder> createState() => _ShaderBuilderState();
}

class _ShaderBuilderState extends State<ShaderBuilder> {
  ui.FragmentShader? _shader;

  @override
  void initState() {
    super.initState();
    _bind();
  }

  @override
  void didUpdateWidget(ShaderBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset == widget.asset) return;
    _release(oldWidget.asset);
    _bind();
  }

  void _bind() {
    final asset = widget.asset;
    if (asset == null) return;
    _shader = asset._program?.fragmentShader();
    if (_shader != null) return;
    asset.addListener(_loaded);
    unawaited(asset.load());
  }

  void _loaded() {
    final asset = widget.asset!;
    asset.removeListener(_loaded);
    setState(() => _shader = asset._program!.fragmentShader());
  }

  void _release(ShaderAsset? asset) {
    asset?.removeListener(_loaded);
    _shader?.dispose();
    _shader = null;
  }

  @override
  void dispose() {
    _release(widget.asset);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _shader);
}
