import 'package:flutter/material.dart';

import '../tokens/app_textures.dart';
import 'page_motion/wall_sheet.dart';

/// Листок бумаги на стене: сгибы, отставшие от стены углы и тень под ними.
///
/// Это снимок белого листа, сделанный сценой `tool/textures/pinned_sheet.py`.
/// Здесь ему дают цвет бумаги и полосы сверху.
class PinnedSheet extends StatelessWidget {
  const PinnedSheet({
    required this.look,
    required this.paper,
    required this.strip,
    required this.stripHeight,
    required this.child,
    this.trim,
    super.key,
  });

  /// Какой из снимков взять: любое число. Соседние листки смяты по-разному.
  final int look;
  final Color paper;
  final Color strip;
  final double stripHeight;
  final Widget child;

  /// Чем листок украшен: снимок с такими же полями, как у самого листка.
  final String? trim;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: WallSheetPart(
              isShade: true,
              child: LayoutBuilder(
                builder: (context, box) {
                  final photo = _photoFor(box.biggest);
                  return _picture(photo.shade, photo.size);
                },
              ),
            ),
          ),
          WallSheetPart(
            isShade: false,
            child: Stack(
              fit: StackFit.passthrough,
              children: [
                Positioned.fill(child: _paper()),
                Material(type: MaterialType.transparency, child: child),
                if (trim case final trim?)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: _picture(trim, _square),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );

  Widget _paper() => LayoutBuilder(
        builder: (context, box) {
          final photo = _photoFor(box.biggest);
          return Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              _picture(photo.sheet, photo.size, dye: paper),
              ClipRect(
                clipper: _StripClipper(stripHeight),
                child: _picture(photo.sheet, photo.size, dye: strip),
              ),
            ],
          );
        },
      );

  _Photo _photoFor(Size size) {
    final wide = size.width > size.height * 1.2;
    final sheets = wide ? AppTextures.wideSheets : AppTextures.squareSheets;
    final shades = wide ? AppTextures.wideShades : AppTextures.squareShades;
    final number = look % sheets.length;
    return (
      sheet: sheets[number],
      shade: shades[number],
      size: wide ? _wide : _square,
    );
  }

  /// Снимок шире листка: вокруг него поля, на которые падает тень.
  Widget _picture(String asset, Size size, {Color? dye}) =>
      FractionallySizedBox(
        widthFactor: 1 + 2 * _margin / size.width,
        heightFactor: 1 + 2 * _margin / size.height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(asset),
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
              colorFilter: dye == null ? null : _dye(dye),
            ),
          ),
        ),
      );

  static const _margin = 32.0;

  /// Каких размеров листки сняты.
  static const _wide = Size(164, 112);
  static const _square = Size(120, 120);

  /// Как светится на снимке ровная бумага.
  static const _flat = 0.6;

  /// Красит белый лист. На тёмной бумаге тот же свет заметен слабее, поэтому
  /// там он усилен.
  static ColorFilter _dye(Color color) {
    final light = color.computeLuminance();
    final contrast = 2.7 - 1.4 * light;
    // Белому листу оставлен запас: иначе света на сгибах не видно.
    final exposure = 1 - 0.05 * light;
    List<double> channel(int index, double value) => [
          for (var i = 0; i < 4; i++)
            i == index ? value * exposure * contrast / _flat : 0,
          255 * value * exposure * (1 - contrast),
        ];
    return ColorFilter.matrix([
      ...channel(0, color.r),
      ...channel(1, color.g),
      ...channel(2, color.b),
      0, 0, 0, 1, 0, //
    ]);
  }
}

typedef _Photo = ({String sheet, String shade, Size size});

/// Верх листка, закрашенный цветом. По бокам и сверху не обрезан: край у
/// бумаги неровный.
class _StripClipper extends CustomClipper<Rect> {
  const _StripClipper(this.height);

  final double height;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(-2, -2, size.width + 2, height);

  @override
  bool shouldReclip(_StripClipper old) => old.height != height;
}
