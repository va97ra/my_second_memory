import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ez_data/ez_data.dart' show ErrorArea, ErrorJournal;

import 'security_provider.dart';

/// Что помешало открыть замок.
enum SecurityGateProblem { wrongPin, pinLocked, biometricsUnavailable }

/// Состояние замка приложения: чем сейчас занят и что не получилось.
///
/// Сам PIN сюда не попадает дальше вызова: он приходит из поля ввода, уходит
/// в сессию и не сохраняется.
class SecurityGateController extends ChangeNotifier {
  SecurityGateController(this._session, {ErrorJournal? journal})
      : _journal = journal;

  final ErrorJournal? _journal;

  final SecuritySessionController _session;

  bool isLoading = true;
  bool showPinFallback = false;
  bool biometricBusy = false;
  bool pinUnlockBusy = false;
  bool setupBusy = false;
  bool offerBiometrics = false;
  SecurityGateProblem? problem;
  String? startupError;

  /// Сколько ещё ждать до следующей попытки PIN после череды ошибок; `null` —
  /// пробовать можно. Отсчитывается здесь же, раз в секунду.
  Duration? retryAfter;
  Timer? _retryTimer;

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _retryTimer?.cancel();
    super.dispose();
  }

  /// Переход между двумя способами открыть замок.
  void switchTo({required bool pinFallback}) {
    if (pinUnlockBusy || biometricBusy) return;
    showPinFallback = pinFallback;
    problem = pinFallback && retryAfter != null
        ? SecurityGateProblem.pinLocked
        : null;
    _notify();
  }

  Future<void>? _starting;

  /// Два нажатия «Повторить» дожидаются одного открытия, в том числе
  /// когда приложение ещё возвращает данные после прерванного импорта.
  Future<void> load() =>
      _starting ??= _load().whenComplete(() => _starting = null);

  Future<void> _load() async {
    if (_disposed) return;
    isLoading = true;
    startupError = null;
    _notify();
    try {
      await _session.load();
      // Ожидание, начатое до перезапуска, продолжается: его видно сразу.
      // Без PIN ждать нечего.
      if (!_disposed && _session.hasPin) await _refreshRetryDelay();
    } on Object catch (error, stack) {
      _journal?.capture(ErrorArea.security, error, stack);
      startupError = error.toString();
    } finally {
      isLoading = false;
      _notify();
    }
  }

  Future<void> createInitialPin(String pin) async {
    if (setupBusy) return;
    if (pin.isEmpty) {
      problem = SecurityGateProblem.wrongPin;
      _notify();
      return;
    }

    setupBusy = true;
    problem = null;
    _notify();
    try {
      await _session.setPin(pin);
      if (_disposed) return;
      offerBiometrics = await _session.canOfferBiometrics().timeout(
            const Duration(seconds: 4),
            onTimeout: () => false,
          );
    } on Object catch (error, stack) {
      _journal?.capture(ErrorArea.security, error, stack);
      // После частичной записи PIN повторно читаем состояние хранилища.
      startupError = error.toString();
    } finally {
      setupBusy = false;
      _notify();
    }
  }

  /// Включает биометрию. Возвращает false, если устройство её не даёт.
  Future<bool> enableInitialBiometrics() async {
    if (biometricBusy) return false;
    biometricBusy = true;
    _notify();
    try {
      return await _session.setBiometricsEnabled(true);
    } on Object catch (error, stack) {
      _journal?.capture(ErrorArea.security, error, stack);
      // PIN уже создан. Ошибка датчика не должна отменять вход по PIN.
      return false;
    } finally {
      biometricBusy = false;
      offerBiometrics = false;
      _notify();
    }
  }

  Future<void> unlockWithPin(String pin) async {
    if (_disposed || pinUnlockBusy || biometricBusy || retryAfter != null) {
      return;
    }
    if (pin.isEmpty) {
      problem = SecurityGateProblem.wrongPin;
      _notify();
      return;
    }

    pinUnlockBusy = true;
    problem = null;
    _notify();
    try {
      final ok = await _session.unlockWithPin(pin);
      problem = ok ? null : SecurityGateProblem.wrongPin;
      if (!ok && !_disposed) await _refreshRetryDelay();
    } on Object catch (error, stack) {
      _journal?.capture(ErrorArea.security, error, stack);
      startupError = error.toString();
    } finally {
      pinUnlockBusy = false;
      _notify();
    }
  }

  Future<void> unlockWithBiometrics() async {
    if (_disposed || biometricBusy || pinUnlockBusy || showPinFallback) return;
    biometricBusy = true;
    problem = null;
    _notify();
    var ok = false;
    try {
      ok = await _session.unlockWithBiometrics();
    } on Object catch (error, stack) {
      _journal?.capture(ErrorArea.security, error, stack);
      // Хранилище может отказать и после ответа датчика. PIN остаётся доступен.
      ok = false;
    } finally {
      // Занятость снимается при любом исходе: иначе после ошибки кнопки замка
      // молчали бы до перезапуска.
      biometricBusy = false;
      problem = ok ? null : SecurityGateProblem.biometricsUnavailable;
      _notify();
    }
  }

  /// Спрашивает у хранилища, ждёт ли замок, и запускает отсчёт.
  Future<void> _refreshRetryDelay() async {
    final delay =
        await _session.pinRetryDelay().timeout(const Duration(seconds: 8));
    if (_disposed) return;
    _retryTimer?.cancel();
    retryAfter = delay;
    if (delay == null) return;
    problem = SecurityGateProblem.pinLocked;
    _retryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final left = (retryAfter ?? Duration.zero) - const Duration(seconds: 1);
      if (left > Duration.zero) {
        retryAfter = left;
      } else {
        timer.cancel();
        retryAfter = null;
        if (problem == SecurityGateProblem.pinLocked) problem = null;
      }
      _notify();
    });
  }

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }
}
