import 'dart:math';

import 'package:ez_design/ez_design.dart';
import 'package:ezhednevnik_v2/src/app/feel/channel_press_feedback.dart';
import 'package:ezhednevnik_v2/src/app/feel/finger_touch.dart';
import 'package:ezhednevnik_v2/src/app/feel/press_place.dart';
import 'package:ezhednevnik_v2/src/app/feel/press_sound.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      ChannelPressFeedback.channel,
      (call) async {
        calls.add(call);
        return null;
      },
    );
  });
  tearDown(() => binding.defaultBinaryMessenger
      .setMockMethodCallHandler(ChannelPressFeedback.channel, null));

  /// Как стоит изначально, с заменой некоторых мест.
  Map<PressPlace, PressSound> chosen([
    Map<PressPlace, PressSound> own = const {},
  ]) =>
      {for (final place in PressPlace.values) place: place.usual, ...own};

  List<Object?> haptics() => [
        for (final call in calls)
          if (call.method == 'haptic') call.arguments
      ];
  List<String> sounds() => [
        for (final call in calls)
          if (call.method == 'play') (call.arguments as Map)['asset'] as String,
      ];

  test('кнопка толкает и звучит дважды: под пальцем и на отпускание', () {
    ChannelPressFeedback(random: Random(1))
      ..configure(
          sounds: chosen({PressPlace.button: PressSound.wood}), haptics: true)
      ..press(PressFeel.key)
      ..release(PressFeel.key);

    expect(haptics(), ['key', 'keyUp']);
    expect(sounds(), hasLength(2));
    expect(sounds().first, startsWith('assets/sounds/wood_'));
    expect(sounds().last, startsWith('assets/sounds/wood_up_'));
  });

  String heard(ChannelPressFeedback feedback, PressFeel feel) {
    calls.clear();
    feedback.press(feel);
    return sounds().single.split('/').last.replaceFirst(RegExp(r'_\d.*'), '');
  }

  test('пока человек не выбирал, звук подобран по смыслу вещи', () {
    final feedback = ChannelPressFeedback()
      ..configure(sounds: chosen(), haptics: true);
    expect({
      for (final feel in PressFeel.values)
        if (feel != PressFeel.tick) feel: heard(feedback, feel),
    }, {
      PressFeel.key: 'soft',
      PressFeel.typing: 'typing',
      PressFeel.latch: 'latch',
      PressFeel.coin: 'coin',
      PressFeel.soft: 'soft',
      PressFeel.day: 'tap',
      PressFeel.card: 'card',
      PressFeel.switchOn: 'toggle',
      PressFeel.switchOff: 'toggle_off',
      PressFeel.done: 'check',
      PressFeel.seal: 'seal',
      PressFeel.discard: 'crumple',
      PressFeel.page: 'page',
    });
  });

  test('каждое место звучит тем, что для него выбрали', () {
    final feedback = ChannelPressFeedback()
      ..configure(
        sounds: chosen({
          PressPlace.day: PressSound.kalimba,
          PressPlace.toggle: PressSound.cup,
          PressPlace.panel: PressSound.off,
        }),
        haptics: false,
      );
    expect(heard(feedback, PressFeel.day), 'kalimba');
    expect(heard(feedback, PressFeel.switchOn), 'cup');
    expect(heard(feedback, PressFeel.switchOff), 'cup');
    expect(heard(feedback, PressFeel.key), 'soft');
    calls.clear();
    feedback
      ..press(PressFeel.latch)
      ..release(PressFeel.latch);
    expect(sounds(), isEmpty);
  });

  test('отпускание слышно у клавиш, а монета дозванивает сама', () {
    final feedback = ChannelPressFeedback()
      ..configure(sounds: chosen(), haptics: false);
    calls.clear();
    feedback
      ..release(PressFeel.typing)
      ..release(PressFeel.latch)
      ..release(PressFeel.coin);
    expect(sounds(), hasLength(2));
    expect(sounds().first, contains('typing_up'));
    expect(sounds().last, contains('latch_up'));
  });

  test('одно исполнение не звучит дважды подряд', () {
    final feedback = ChannelPressFeedback(random: Random(2))
      ..configure(sounds: chosen(), haptics: false);
    for (var i = 0; i < 30; i++) {
      feedback.press(PressFeel.soft);
    }
    final played = sounds();
    for (var i = 1; i < played.length; i++) {
      expect(played[i], isNot(played[i - 1]));
    }
    expect(haptics(), isEmpty);
  });

  Map<Object?, Object?> lastPlayed() =>
      calls.lastWhere((call) => call.method == 'play').arguments as Map;

  test('частые нажатия звучат тише первого', () async {
    final feedback = ChannelPressFeedback()
      ..configure(sounds: chosen(), haptics: false);
    await Future<void>.delayed(const Duration(milliseconds: 420));
    feedback.press(PressFeel.soft);
    final first = lastPlayed()['volume']! as double;
    feedback.press(PressFeel.soft);
    final second = lastPlayed()['volume']! as double;
    expect(second / first, inInclusiveRange(0.69, 0.75));
  });

  group('звук отвечает на то, как нажали', () {
    var now = Duration.zero;
    late FingerTouch touch;
    late ChannelPressFeedback feedback;

    PointerDownEvent down(double radius, {double pressure = 1}) =>
        PointerDownEvent(
          pointer: 1,
          radiusMajor: radius,
          pressure: pressure,
        );

    Map<Object?, Object?> strike(double radius, {double pressure = 1}) {
      now += const Duration(seconds: 1);
      touch.observe(down(radius, pressure: pressure));
      feedback.press(PressFeel.typing);
      return lastPlayed();
    }

    setUp(() {
      now = Duration.zero;
      touch = FingerTouch(clock: () => now);
      feedback = ChannelPressFeedback(touch: touch)
        ..configure(sounds: chosen(), haptics: false);
      for (final radius in [20.0, 22.0, 19.0, 21.0, 20.0, 18.0, 21.0]) {
        strike(radius);
      }
    });

    test('большой отпечаток: громче, маленький: тише и глуше', () {
      final hard = strike(30);
      final soft = strike(11);
      expect(hard['asset'], contains('/typing_'));
      expect(hard['asset'], isNot(contains('light')));
      expect(soft['asset'], contains('/typing_light_'));
      expect(hard['volume']! as double, greaterThan(soft['volume']! as double));
    });

    test('экран, который меряет силу, слышно и при одном отпечатке', () {
      for (var i = 0; i < 20; i++) {
        strike(20, pressure: 0.4);
      }
      final hard = strike(20, pressure: 0.7)['volume']! as double;
      final soft = strike(20, pressure: 0.2)['volume']! as double;
      expect(hard, greaterThan(soft));
    });

    test('экран без размера отпечатка нажимает всегда одинаково', () {
      touch = FingerTouch(clock: () => now);
      for (var i = 0; i < 10; i++) {
        touch.observe(down(0));
        expect(touch.strike, 0.5);
      }
    });

    test('отдёрнутый палец отпускает клавишу резче', () {
      touch.observe(down(20));
      now += const Duration(milliseconds: 50);
      feedback.release(PressFeel.typing);
      final quick = lastPlayed();
      touch.observe(down(20));
      now += const Duration(milliseconds: 600);
      feedback.release(PressFeel.typing);
      final slow = lastPlayed();
      expect(quick['asset'], contains('typing_up'));
      expect(
          quick['volume']! as double, greaterThan(slow['volume']! as double));
    });

    test('листок снимают после касания: считается самый большой отпечаток', () {
      for (var i = 0; i < 6; i++) {
        touch
          ..observe(down(20))
          ..observe(const PointerUpEvent(pointer: 1, radiusMajor: 20));
      }
      touch
        ..observe(down(20))
        ..observe(const PointerMoveEvent(pointer: 1, radiusMajor: 32));
      now += const Duration(seconds: 1);
      expect(touch.weight, greaterThan(0.5));
      final wide = touch.weight;
      touch.observe(down(20));
      expect(touch.weight, lessThan(wide));
    });
  });

  test('выключенный звук молчит, а толчок остаётся', () {
    ChannelPressFeedback()
      ..configure(sounds: const {}, haptics: true)
      ..press(PressFeel.done)
      ..press(PressFeel.page);
    expect(sounds(), isEmpty);
    expect(haptics(), ['done', 'page']);
  });

  test('на компьютере толкать нечем', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    ChannelPressFeedback()
      ..configure(sounds: const {}, haptics: true)
      ..press(PressFeel.key);
    debugDefaultTargetPlatformOverride = null;
    expect(calls, isEmpty);
  });

  test('шуршание страницы длится столько же, сколько летит листок', () async {
    for (var take = 1; take <= PressSound.page.takes; take++) {
      final wave = await rootBundle.load('assets/sounds/page_$take.wav');
      final sound = wave.buffer.asInt16List(wave.offsetInBytes + 44);
      final peak = sound.fold(0, (top, value) => max(top, value.abs()));
      // Тише этого после шуршания уже ничего не слышно.
      final last = sound.lastIndexWhere((value) => value.abs() > peak * 0.05);
      expect(
        last / 48,
        closeTo(paperRustle.inMilliseconds, 25),
        reason: 'page_$take',
      );
    }
  });

  test('каждый звук, который могут попросить, лежит в сборке', () async {
    ChannelPressFeedback().prepareAll();
    final assets = (calls.single.arguments as List).cast<String>();
    expect(assets.toSet(), hasLength(assets.length));
    for (final asset in assets) {
      final wave = await rootBundle.load(asset);
      expect(wave.lengthInBytes, greaterThan(1000), reason: asset);
      // Другую частоту телефон играет в обход быстрой дорожки, и кнопку слышно
      // с опозданием.
      expect(wave.getUint32(24, Endian.little), 48000, reason: asset);
    }
  });
}
