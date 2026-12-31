import 'dart:async';
import 'dart:math' as math;

import 'package:ez_design/ez_design.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'finger_touch.dart';
import 'press_place.dart';
import 'press_sound.dart';

/// Отклик на нажатие средствами системы: толчок у телефона, звук у телефона и
/// у Windows. Звук идёт как системный отклик, поэтому на Android молчит в
/// беззвучном режиме и не прерывает музыку.
///
/// Вещь отвечает так, как её нажали: на сильный удар громче, на лёгкий тише,
/// глуше и выше, а отдёрнутый палец отпускает клавишу резче.
class ChannelPressFeedback implements PressFeedback {
  ChannelPressFeedback({math.Random? random, FingerTouch? touch})
      : _random = random ?? math.Random(),
        touch = touch ?? FingerTouch();

  static const channel = MethodChannel('ezhednevnik_v2/feel');

  /// Слабее этого удара клавиша не доходит до дна и звучит глуше.
  static const _lightStrike = 0.36;

  /// Пауза между нажатиями, после которой звук снова в полную силу.
  static const _calmGap = Duration(milliseconds: 400);

  final math.Random _random;

  /// Палец, который нажимает: по нему звук узнаёт силу и скорость.
  final FingerTouch touch;

  /// Что где звучит. Пусто, если звук выключен целиком.
  Map<PressPlace, PressSound> _sounds = const {};
  bool _haptics = false;
  int _lastTake = 0;
  final Stopwatch _sinceLast = Stopwatch()..start();

  void configure({
    required Map<PressPlace, PressSound> sounds,
    required bool haptics,
  }) {
    _haptics = haptics;
    _sounds = sounds;
    _load(sounds.values.toSet());
  }

  /// Готовит все звуки на выбор: их сейчас будут слушать подряд.
  void prepareAll() => _load(PressSound.values);

  /// Отклик, который на любое нажатие отвечает звуком [sound]: клавиша, на
  /// которой он написан, звучит им самим.
  PressFeedback sample(PressSound sound) => _Sample(this, sound);

  /// Заранее, чтобы нажатие прозвучало вместе с пальцем, а не после.
  void _load(Iterable<PressSound> sounds) {
    final assets = [
      for (final sound in sounds)
        for (final stem in sound.stems)
          for (var take = 1; take <= sound.takes; take++) _asset(stem, take),
    ];
    if (assets.isNotEmpty) _invoke('load', assets);
  }

  @override
  void press(PressFeel feel) {
    _vibrate(switch (feel) {
      PressFeel.key ||
      PressFeel.typing ||
      PressFeel.latch ||
      PressFeel.coin =>
        'key',
      PressFeel.soft || PressFeel.day || PressFeel.card => 'soft',
      PressFeel.switchOn || PressFeel.switchOff => 'toggle',
      PressFeel.done || PressFeel.discard => 'done',
      PressFeel.seal => 'seal',
      PressFeel.page => 'page',
      PressFeel.tick => 'tick',
    });
    final sound = _sounds[PressPlace.of(feel)];
    if (sound == null) return;
    if (sound == PressSound.toggle && feel == PressFeel.switchOff) {
      _play(sound, PressSound.switchedOff, volume: _loudness(touch.weight));
    } else {
      _strike(sound, travels: feel.travels);
    }
  }

  @override
  void release(PressFeel feel) {
    _vibrate('keyUp');
    final sound = _sounds[PressPlace.of(feel)];
    if (sound != null) _lift(sound);
  }

  void _lift(PressSound sound) {
    if (!sound.struck) return;
    _play(
      sound,
      '${sound.stem}_up',
      volume: (0.6 + 0.4 * touch.quickness) * (0.7 + 0.3 * touch.weight),
    );
  }

  /// Удар. Вещь с ходом звучит под пальцем и знает только, как он лёг, а
  /// остальные отвечают на отпускание, когда касание известно целиком.
  void _strike(PressSound sound, {required bool travels}) {
    final force = travels ? touch.strike : touch.weight;
    final light = sound.struck && force < _lightStrike;
    _play(
      sound,
      light ? '${sound.stem}_light' : sound.stem,
      volume: _loudness(force),
    );
  }

  double _loudness(double force) => (0.55 + 0.45 * force) * _pace();

  void _vibrate(String kind) {
    if (!_haptics || defaultTargetPlatform != TargetPlatform.android) return;
    _invoke('haptic', kind);
  }

  /// Высота у записи своя: стоит её изменить на лету, и телефон играет звук
  /// вдвое позже.
  void _play(PressSound sound, String stem, {required double volume}) {
    if (sound == PressSound.off) return;
    // Любое исполнение, кроме прозвучавшего только что.
    _lastTake =
        (_lastTake + 1 + _random.nextInt(sound.takes - 1)) % sound.takes;
    _invoke('play', {'asset': _asset(stem, _lastTake + 1), 'volume': volume});
  }

  /// Чем чаще нажимают, тем тише: на калькуляторе цифры сыплются подряд, и в
  /// полную силу каждая из них быстро утомляет.
  double _pace() {
    final gap = _sinceLast.elapsedMilliseconds / _calmGap.inMilliseconds;
    _sinceLast.reset();
    return 1 - 0.3 * (1 - gap.clamp(0.0, 1.0));
  }

  static String _asset(String stem, int take) =>
      'assets/sounds/${stem}_$take.wav';

  /// Кнопка не ждёт отклика и не ломается без него.
  void _invoke(String method, Object argument) {
    unawaited(() async {
      try {
        await channel.invokeMethod<void>(method, argument);
      } on MissingPluginException {
        // У этой системы такого отклика нет.
      } on PlatformException {
        // Звук занят или устройство отключили.
      }
    }());
  }
}

class _Sample implements PressFeedback {
  const _Sample(this._feedback, this._sound);

  final ChannelPressFeedback _feedback;
  final PressSound _sound;

  @override
  void press(PressFeel feel) {
    _feedback
      .._vibrate('key')
      .._strike(_sound, travels: feel.travels);
  }

  @override
  void release(PressFeel feel) {
    _feedback
      .._vibrate('keyUp')
      .._lift(_sound);
  }
}
