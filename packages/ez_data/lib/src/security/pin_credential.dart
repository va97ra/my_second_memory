import 'dart:convert';

import 'package:cryptography/cryptography.dart';

import 'app_cipher.dart';

/// Одна запись в защищённом хранилище. В версии 2 PIN непосредственно
/// открывал данные, а соль хранилась отдельно. В версии 3 PIN открывает
/// ключ данных. При смене PIN сохраняется сам ключ, в том числе из v2.
final class PinCredential {
  const PinCredential._(this.verifier, this._salt, this._wrappedKey);

  static const _version = 3;
  final String verifier;
  final String _salt;
  final String? _wrappedKey;

  static PinCredential parse(String encoded, {String? legacySalt}) {
    final fields = jsonDecode(encoded) as Map<String, dynamic>;
    if (!fields.containsKey('version')) {
      if (fields['cipherText'] is! String ||
          fields['nonce'] is! String ||
          fields['mac'] is! String) {
        throw const FormatException('Invalid legacy PIN record');
      }
      return PinCredential._(encoded, legacySalt ?? '', null);
    }
    if (fields['version'] != _version ||
        fields['salt'] is! String ||
        fields['wrappedKey'] is! String ||
        fields['verifier'] is! String) {
      throw const FormatException('Unsupported PIN record');
    }
    return PinCredential._(fields['verifier'] as String,
        fields['salt'] as String, fields['wrappedKey'] as String);
  }

  static Future<String> seal(String pin, AppCipher data) async {
    if (pin.trim().isEmpty) throw ArgumentError('PIN must not be empty');
    final salt = AppCipher.randomSalt();
    final wrapping = await AppCipher.fromPin(pin: pin, salt: salt);
    try {
      final encoded = jsonEncode({
        'version': _version,
        'salt': base64Encode(salt),
        'wrappedKey':
            await wrapping.encryptString(base64Encode(data.exportKeyBytes())),
        'verifier': await data.encryptString('pin-ok'),
      });
      // Проверяем тем же путём, каким открывается сохранённая запись.
      final verified = await parse(encoded)._unwrap(wrapping);
      if (verified == null) throw StateError('PIN verification failed');
      verified.destroy();
      return encoded;
    } finally {
      wrapping.destroy();
    }
  }

  Future<bool> matches(AppCipher cipher) async {
    try {
      return await cipher.decryptString(verifier) == 'pin-ok';
    } on SecretBoxAuthenticationError {
      return false;
    }
  }

  Future<AppCipher?> unlock(String pin) async {
    if (_salt.isEmpty) throw const FormatException('PIN salt is missing');
    final derived =
        await AppCipher.fromPin(pin: pin, salt: base64Decode(_salt));
    if (_wrappedKey == null) return _verified(derived);
    try {
      return await _unwrap(derived);
    } finally {
      derived.destroy();
    }
  }

  Future<AppCipher?> _unwrap(AppCipher wrapping) async {
    final String raw;
    try {
      raw = await wrapping.decryptString(_wrappedKey!);
    } on SecretBoxAuthenticationError {
      return null;
    }
    final key = base64Decode(raw);
    try {
      if (key.length != 32) throw const FormatException('Invalid data key');
      return await _verified(AppCipher.fromKeyBytes(key));
    } finally {
      key.fillRange(0, key.length, 0);
    }
  }

  Future<AppCipher?> _verified(AppCipher data) async {
    var accepted = false;
    try {
      accepted = await matches(data);
      return accepted ? data : null;
    } finally {
      if (!accepted) data.destroy();
    }
  }
}
