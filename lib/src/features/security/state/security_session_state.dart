import 'package:ez_data/ez_data.dart';

class SecuritySessionState {
  const SecuritySessionState({
    this.ready = true,
    this.recoveryRequired = false,
    this.setupCompleted = false,
    this.hasPin = false,
    this.isUnlocked = false,
    this.biometricsEnabled = false,
    this.cipher,
  });

  /// До чтения защищённого хранилища отсутствие PIN ещё не установлено.
  final bool ready;
  final bool recoveryRequired;
  final bool setupCompleted;
  final bool hasPin;
  final bool isUnlocked;
  final bool biometricsEnabled;
  final AppCipher? cipher;

  /// Доступны ли зашифрованные данные прямо сейчас.
  ///
  /// PIN не задан — скрывать нечего, доступ открыт; задан — только после
  /// разблокировки. Это правило одно на всё приложение: по нему пускает
  /// экран-замок и по нему же решает, можно ли синхронизироваться.
  bool get canReadData => ready && (!hasPin || isUnlocked);

  /// Обзор последних приложений не должен оставлять видимую копию
  /// открытой записи после блокировки. По умолчанию закрываем и запуск.
  bool get privatePreview => !ready || recoveryRequired || hasPin;

  SecuritySessionState copyWith({
    bool? ready,
    bool? setupCompleted,
    bool? hasPin,
    bool? isUnlocked,
    bool? biometricsEnabled,
    AppCipher? cipher,
    bool clearCipher = false,
  }) {
    return SecuritySessionState(
      ready: ready ?? this.ready,
      recoveryRequired: recoveryRequired,
      setupCompleted: setupCompleted ?? this.setupCompleted,
      hasPin: hasPin ?? this.hasPin,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      biometricsEnabled: biometricsEnabled ?? this.biometricsEnabled,
      cipher: clearCipher ? null : cipher ?? this.cipher,
    );
  }
}
