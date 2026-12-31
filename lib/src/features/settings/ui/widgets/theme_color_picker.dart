import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import 'theme_color_track.dart';

/// Палитра карточки темы: оттенок, яркость и прозрачность тремя полосами.
///
/// На каждом движении ручки цвет уходит в [onChanged], чтобы образцы и сама
/// тема менялись под пальцем; [onChangeEnd] — когда его отпустили.
class ThemeColorPicker extends StatefulWidget {
  const ThemeColorPicker({
    super.key,
    required this.color,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final Color color;
  final ValueChanged<Color> onChanged;
  final VoidCallback onChangeEnd;

  /// Совсем прозрачный цвет пропал бы с бумаги: нижний предел — четверть.
  static const minOpacity = 0.25;

  @override
  State<ThemeColorPicker> createState() => _ThemeColorPickerState();
}

class _ThemeColorPickerState extends State<ThemeColorPicker> {
  static const _hues = LinearGradient(
    colors: [
      Color(0xFFFF3333),
      Color(0xFFFFFF33),
      Color(0xFF33FF33),
      Color(0xFF33FFFF),
      Color(0xFF3333FF),
      Color(0xFFFF33FF),
      Color(0xFFFF3333),
    ],
  );

  late ColorTone _tone;
  late double _opacity;
  Color? _lastEmitted;

  @override
  void initState() {
    super.initState();
    _read(widget.color);
  }

  @override
  void didUpdateWidget(covariant ThemeColorPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Свой же цвет, вернувшийся сверху, ручки не двигает: разбор цвета обратно
    // на оттенок и светлоту округляет их, и ручка уползала бы на каждом кадре.
    if (widget.color != _lastEmitted && widget.color != oldWidget.color) {
      _read(widget.color);
    }
  }

  void _read(Color color) {
    _tone = ColorTone.fromColor(color.withValues(alpha: 1));
    _opacity = color.a.clamp(ThemeColorPicker.minOpacity, 1.0);
  }

  void _emit({ColorTone? tone, double? opacity}) {
    setState(() {
      _tone = tone ?? _tone;
      _opacity = (opacity ?? _opacity).clamp(ThemeColorPicker.minOpacity, 1.0);
    });
    final color = _tone.color.withValues(alpha: _opacity);
    _lastEmitted = color;
    widget.onChanged(color);
  }

  double get _opacityPosition =>
      (_opacity - ThemeColorPicker.minOpacity) /
      (1 - ThemeColorPicker.minOpacity);

  double _opacityAt(double position) =>
      ThemeColorPicker.minOpacity +
      position.clamp(0.0, 1.0) * (1 - ThemeColorPicker.minOpacity);

  @override
  Widget build(BuildContext context) {
    final isRu = Localizations.localeOf(context).languageCode == 'ru';
    final solid = _tone.color;
    final faint = Color.alphaBlend(
      solid.withValues(alpha: ThemeColorPicker.minOpacity),
      AppPalette.paper,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ThemeColorTrack(
          key: const ValueKey('theme_color_hue'),
          label: isRu ? 'Цвет' : 'Colour',
          value: _tone.hue / 360,
          gradient: _hues,
          thumbColor: _tone.thumbColor,
          onChanged: (position) => _emit(tone: _tone.withHuePosition(position)),
          onChangeEnd: widget.onChangeEnd,
          step: 0.02,
        ),
        ThemeColorTrack(
          key: const ValueKey('theme_color_brightness'),
          label: isRu ? 'Яркость' : 'Brightness',
          value: _tone.tone,
          gradient: LinearGradient(
            colors: [_tone.lightestColor, _tone.vividColor, _tone.darkestColor],
            stops: const [0, 0.5, 1],
          ),
          thumbColor: solid,
          onChanged: (position) =>
              _emit(tone: _tone.withTonePosition(position)),
          onChangeEnd: widget.onChangeEnd,
          step: 0.04,
        ),
        ThemeColorTrack(
          key: const ValueKey('theme_color_opacity'),
          label: isRu ? 'Прозрачность' : 'Opacity',
          value: _opacityPosition,
          gradient: LinearGradient(colors: [faint, solid]),
          thumbColor: Color.alphaBlend(
              solid.withValues(alpha: _opacity), AppPalette.paper),
          onChanged: (position) => _emit(opacity: _opacityAt(position)),
          onChangeEnd: widget.onChangeEnd,
          step: 0.05,
        ),
      ],
    );
  }
}
