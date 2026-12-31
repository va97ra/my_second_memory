import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:ez_design/ez_design.dart';
import 'package:ez_design/src/components/page_motion/sheet_flight_painter.dart';
import 'package:ez_design/src/components/page_motion/sheet_pose.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _card = ValueKey('card');
const _landing = ValueKey('landing');

void main() {
  group('листок в полёте', () {
    const page = Size(360, 700);
    const card = Rect.fromLTWH(12, 100, 160, 110);
    const landing = Rect.fromLTWH(12, 60, 336, 560);
    SheetPose pose(double openness) => SheetPose(
          page: page,
          card: card,
          landing: landing,
          openness: openness,
        );

    test('на стене лежит ровно на месте карточки лицом к нам', () {
      final hung = pose(0);
      expect(hung.at(0, 0), _near(card.topLeft));
      expect(hung.at(1, 1), _near(card.bottomRight));
      expect(hung.frontAt(0.4, 0.5, 0.5), isTrue);
    });

    test('раскрытый ложится ровно на лист оборотом к нам', () {
      final open = pose(1);
      expect(open.at(1, 0), _near(landing.topLeft));
      expect(open.at(0, 1), _near(landing.bottomRight));
      expect(open.frontAt(0.4, 0.5, 0.5), isFalse);
    });

    test('подлетая, поднимается над стеной и гнётся', () {
      expect(pose(0.5).lift, greaterThan(0.9));
      final flying = pose(0.3);
      final middle = flying.at(0.5, 0.5);
      final straight = (flying.at(0, 0.5) + flying.at(1, 0.5)) / 2;
      expect((middle - straight).distance, greaterThan(0.5));
      // Согнутый лист освещён неровно.
      final light = [
        for (final u in const [0.0, 0.25, 0.5, 0.75, 1.0])
          pose(0.4).lightAt(u, 0.5),
      ]..sort();
      expect(light.last - light.first, greaterThan(0.02), reason: '$light');
    });
  });

  testWidgets('листок снимают со стены и вешают обратно', (tester) async {
    final wall = await _pumpWall(tester);

    await tester.tap(find.byKey(_card));
    await _flightStarts(tester);
    expect(find.byKey(_landing), findsOneWidget);
    await tester.pumpAndSettle();
    expect(_flight, findsNothing);

    unawaited(wall.close());
    await _flightStarts(tester);
    await tester.pumpAndSettle();
    expect(_flight, findsNothing);
    expect(find.byKey(_card), findsOneWidget);
  });

  testWidgets('листок летит, пока слышно шуршание, и ложится вместе с ним',
      (tester) async {
    final wall = await _pumpWall(tester);
    for (final move in [
      () => tester.tap(find.byKey(_card)),
      () async => unawaited(wall.close()),
    ]) {
      await move();
      await _flightStarts(tester);
      var flown = Duration.zero;
      const frame = Duration(milliseconds: 10);
      while (_flight.evaluate().isNotEmpty) {
        await tester.pump(frame);
        flown += frame;
      }
      expect(flown, greaterThanOrEqualTo(paperRustle));
      // Несколько кадров уходит на снимки обеих страниц.
      expect(flown, lessThan(paperRustle + const Duration(milliseconds: 80)));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('снятый листок улетает без тени: она остаётся на стене',
      (tester) async {
    final page = GlobalKey();
    await tester.pumpWidget(MaterialApp(
      home: RepaintBoundary(
        key: page,
        child: Align(
          child: WallSheet(
            id: 'mail',
            pin: Offset.zero,
            child: SizedBox(
              width: 100,
              height: 60,
              child: Stack(children: const [
                Positioned.fill(
                  child: WallSheetPart(
                    isShade: true,
                    child: ColoredBox(color: Color(0xFF000000)),
                  ),
                ),
                // Правый угол бумаги загнут: под ним видна тень.
                Positioned.fill(
                  right: 20,
                  child: WallSheetPart(
                    isShade: false,
                    child: ColoredBox(color: Color(0xFFFFFFFF)),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    ));
    final hung = hungSheetOn(page, 'mail')!;
    addTearDown(hung.wall.dispose);
    Future<Color> at(ui.Image picture, Offset point) async {
      final bytes =
          await tester.runAsync(() => picture.toByteData()) as ByteData;
      final density = picture.width / (100 + 2 * RenderWallSheet.margin);
      final spot = point.translate(
            RenderWallSheet.margin,
            RenderWallSheet.margin,
          ) *
          density;
      final offset = (spot.dy.floor() * picture.width + spot.dx.floor()) * 4;
      return Color.fromARGB(
        bytes.getUint8(offset + 3),
        bytes.getUint8(offset),
        bytes.getUint8(offset + 1),
        bytes.getUint8(offset + 2),
      );
    }

    const corner = Offset(90, 30);
    const middle = Offset(40, 30);
    expect(await at(hung.face, corner), const Color(0x00000000));
    expect(await at(hung.face, middle), const Color(0xFFFFFFFF));
    expect(await at(hung.shade, corner), const Color(0xFF000000));
    expect(await at(hung.shade, middle), const Color(0xFF000000));
    hung.face.dispose();
    hung.shade.dispose();
  });

  testWidgets('удалённому листку некуда вернуться: страница сворачивается',
      (tester) async {
    final wall = await _pumpWall(tester);
    await tester.tap(find.byKey(_card));
    await tester.pumpAndSettle();

    wall.hasCard = false;
    unawaited(wall.close());
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      expect(_flight, findsNothing);
    }
    await tester.pumpAndSettle();
    expect(find.byKey(_landing), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('с выключенными движениями листок не летает', (tester) async {
    await _pumpWall(tester, still: true);
    await tester.tap(find.byKey(_card));
    await tester.pump();
    await tester.pump();
    expect(_flight, findsNothing);
    expect(find.byKey(_landing), findsOneWidget);
  });
}

final _flight = find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is SheetFlightPainter,
);

Matcher _near(Offset place) => predicate<Offset>(
      (point) => (point - place).distance < 0.01,
      'рядом с $place',
    );

Future<void> _flightStarts(WidgetTester tester) async {
  for (var i = 0; i < 8 && _flight.evaluate().isEmpty; i++) {
    await tester.pump();
  }
  expect(_flight, findsOneWidget);
  // Листок трогается, когда сняты картинки обеих страниц.
  for (var i = 0; i < 4; i++) {
    await tester.pump();
  }
}

Future<_WallState> _pumpWall(WidgetTester tester, {bool still = false}) async {
  await tester.binding.setSurfaceSize(const Size(360, 700));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final wall = GlobalKey<_WallState>();
  await tester.pumpWidget(MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(360, 700),
        disableAnimations: still,
      ),
      child: _Wall(key: wall),
    ),
  ));
  await tester.pumpAndSettle();
  return wall.currentState!;
}

/// Стена с одним листком и страница, которая за ним открывается.
class _Wall extends StatefulWidget {
  const _Wall({super.key});

  @override
  State<_Wall> createState() => _WallState();
}

class _WallState extends State<_Wall> {
  final _frame = GlobalKey<PageMotionFrameState>();
  bool hasCard = true;
  bool _open = false;

  Future<void> close() => _move(PageMotion.close, open: false);

  Future<void> _move(PageMotion motion, {required bool open}) =>
      _frame.currentState!.move(
        motion,
        () => setState(() => _open = open),
      );

  @override
  Widget build(BuildContext context) => PageMotionFrame(
        key: _frame,
        child: ColoredBox(
          color: Colors.grey,
          child: _open
              ? const Padding(
                  padding: EdgeInsets.fromLTRB(12, 60, 12, 80),
                  child: SheetLanding(
                    child: ColoredBox(key: _landing, color: Colors.white),
                  ),
                )
              : Align(
                  alignment: const Alignment(-0.8, -0.6),
                  child: hasCard ? _sheet() : null,
                ),
        ),
      );

  Widget _sheet() => WallSheet(
        id: 'card',
        pin: const Offset(0, 7),
        child: GestureDetector(
          key: _card,
          onTap: () => unawaited(_move(PageMotion.open, open: true)),
          child: const ColoredBox(
            color: Colors.amber,
            child: SizedBox(width: 160, height: 110),
          ),
        ),
      );
}
