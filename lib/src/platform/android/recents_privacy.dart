import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _privacy = MethodChannel('ezhednevnik_v2/privacy');

/// До получения первого состояния Android скрывает снимок по умолчанию.
Future<void> setPrivatePreview(bool hidden) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await _privacy.invokeMethod<void>('privatePreview', hidden);
  } on MissingPluginException {
    // Widget tests and other hosts have no Android task preview.
  } on PlatformException {
    // A host failure must not interfere with locking the diary itself.
  }
}
