import 'package:ez_data/ez_data.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('ezhednevnik_v2/diagnostics');

/// Читаем на следующем старте. При падении процесса сам Flutter может
/// уже не успеть записать ошибку. Доступ к дневнику здесь не нужен.
Future<void> collectAndroidFailures(ErrorJournal journal) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    final data = await _channel
        .invokeMapMethod<String, Object?>('recentFailures')
        .timeout(const Duration(seconds: 5));
    if (data
        case {
          'version': final String version,
          'api': final int api,
          'exits': final List events
        }) {
      journal.build = JournalBuild(version: version, androidApi: api);
      for (final event in events) {
        if (event
            case {'at': final int millis, 'reason': final String reason}) {
          final failure = ProcessFailure.values.asNameMap()[reason];
          if (failure == null || millis <= 0 || millis > 8640000000000000) {
            continue;
          }
          await journal.record(failure, null,
              at: DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true),
              area: ErrorArea.android);
        }
      }
    }
  } on Object catch (error, stack) {
    journal.capture(ErrorArea.android, error, stack);
  }
}
