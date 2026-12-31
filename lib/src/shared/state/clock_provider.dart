import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Который час, с точностью до минуты. Идёт, пока на него кто-то смотрит.
final minuteProvider = Provider.autoDispose<DateTime>((ref) {
  final now = DateTime.now();
  // До начала следующей минуты, иначе часы отставали бы от системных.
  final timer = Timer(Duration(seconds: 60 - now.second), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return now;
});
