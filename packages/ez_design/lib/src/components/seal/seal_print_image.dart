import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

import '../../tokens/app_textures.dart';

/// Белый оттиск печати со словом внутри: цвет ему даёт тот, кто показывает.
///
/// Рисуется один раз на слово и размер, дальше его хранит общий кэш картинок.
/// Чернила легли неровно, и эту неровность даёт снимок: на каждом кадре
/// проедать ею каждый листок было бы дорого.
@immutable
class SealPrintImage extends ImageProvider<SealPrintImage> {
  const SealPrintImage({required this.word, required this.side});

  final String word;

  /// Сторона картинки в точках экрана.
  final int side;

  @override
  Future<SealPrintImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    SealPrintImage key,
    ImageDecoderCallback decode,
  ) =>
      OneFrameImageStreamCompleter(_stamp(key));

  static Future<ImageInfo> _stamp(SealPrintImage key) async {
    final file = await rootBundle.load(AppTextures.sealInk);
    final codec = await ui.instantiateImageCodec(file.buffer.asUint8List());
    final ink = (await codec.getNextFrame()).image;
    codec.dispose();

    final side = key.side.toDouble();
    final sheet = Offset.zero & Size.square(side);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..saveLayer(sheet, Paint())
      ..translate(side / 2, side / 2)
      ..scale(side / 2);
    _draw(canvas, key.word);
    canvas
      ..scale(2 / side)
      ..translate(-side / 2, -side / 2)
      ..drawImageRect(
        ink,
        Offset.zero & Size(ink.width.toDouble(), ink.height.toDouble()),
        sheet,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..filterQuality = FilterQuality.medium,
      )
      ..restore();
    final picture = recorder.endRecording();
    final image = await picture.toImage(key.side, key.side);
    picture.dispose();
    ink.dispose();
    return ImageInfo(image: image);
  }

  /// Половина высоты слова и линейки над ним и под ним, в радиусах печати.
  static const _half = 0.19;
  static const _rule = 0.30;
  static const _innerRing = 0.86;

  static void _draw(Canvas canvas, String word) {
    const white = Color(0xFFFFFFFF);
    Paint line(double width) => Paint()
      ..color = white
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    canvas
      ..drawCircle(Offset.zero, 0.955, line(0.08))
      ..drawCircle(Offset.zero, _innerRing, line(0.032));

    final reach = math.sqrt(_innerRing * _innerRing - _rule * _rule);
    final star = Paint()..color = white;
    for (final way in const [-1.0, 1.0]) {
      canvas.drawLine(
        Offset(-reach, _rule * way),
        Offset(reach, _rule * way),
        line(0.032),
      );
      canvas
        ..drawPath(_star(Offset(0, 0.57 * way), 0.125), star)
        ..drawPath(_star(Offset(-0.32, 0.52 * way), 0.08), star)
        ..drawPath(_star(Offset(0.32, 0.52 * way), 0.08), star);
    }
    _write(canvas, word);
  }

  static Path _star(Offset center, double radius) => Path()
    ..addPolygon([
      for (var i = 0; i < 10; i++)
        center +
            Offset.fromDirection(
              math.pi * (i / 5 - 0.5),
              i.isEven ? radius : radius * 0.42,
            ),
    ], true);

  /// Слово сжато так, чтобы занять всю полосу: на печатях буквы узкие и высокие.
  /// Короткое шире обычного почти не растягивают.
  static void _write(Canvas canvas, String word) {
    const size = 100.0;
    // Прописные занимают 0,7 кегля, снизу под ними пустое место строки.
    const capital = 0.7 * size;
    TextPainter painter(Paint paint) => TextPainter(
          text: TextSpan(
            text: word,
            style: TextStyle(
              fontFamily: 'PTSans',
              fontWeight: FontWeight.w700,
              fontSize: size,
              foreground: paint,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
    const white = Color(0xFFFFFFFF);
    final fill = painter(Paint()..color = white);
    // Сжатые буквы худеют: обводка возвращает им толщину.
    final edge = painter(Paint()
      ..color = white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5);
    final room =
        2 * (math.sqrt(_innerRing * _innerRing - _half * _half) - 0.06);
    const tall = 2 * _half / capital;
    final wide = math.min(room / fill.width, tall * 1.2);
    final baseline = fill.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    canvas
      ..save()
      ..scale(wide, tall)
      ..translate(-fill.width / 2, capital / 2 - baseline);
    edge.paint(canvas, Offset.zero);
    fill.paint(canvas, Offset.zero);
    canvas.restore();
    fill.dispose();
    edge.dispose();
  }

  @override
  bool operator ==(Object other) =>
      other is SealPrintImage && other.word == word && other.side == side;

  @override
  int get hashCode => Object.hash(word, side);
}
