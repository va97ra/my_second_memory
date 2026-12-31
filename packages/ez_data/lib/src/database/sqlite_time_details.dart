import 'dart:convert';

/// Drift stores whole Unix seconds in the existing INTEGER columns. Retain
/// only the remainder and the UTC flag that those columns cannot represent.
/// A row from an older version has no details and keeps its original dates.
class SqliteTimeDetails {
  SqliteTimeDetails(String? raw)
      : _details =
            raw == null ? const {} : jsonDecode(raw) as Map<String, dynamic>;

  final Map<String, dynamic> _details;

  // Drift truncates towards zero, including dates before 1970.
  static int _seconds(DateTime date) =>
      date.millisecondsSinceEpoch ~/ Duration.millisecondsPerSecond;

  /// The exact value an older database would return for [original].
  static bool isLegacyTime(DateTime stored, DateTime original) =>
      stored.microsecondsSinceEpoch ==
      _seconds(original) * Duration.microsecondsPerSecond;

  static String? encode(Map<String, DateTime?> dates) {
    final result = <String, Object>{};
    for (final entry in dates.entries) {
      final date = entry.value;
      if (date == null) continue;
      final micros = date.microsecondsSinceEpoch -
          _seconds(date) * Duration.microsecondsPerSecond;
      if (micros == 0 && !date.isUtc) continue;
      result[entry.key] = {
        if (micros != 0) 'us': micros,
        if (date.isUtc) 'utc': true,
      };
    }
    return result.isEmpty ? null : jsonEncode(result);
  }

  DateTime read(String field, DateTime seconds) {
    final part = _details[field] as Map<String, dynamic>?;
    if (part == null) return seconds;
    final micros = part['us'] as int? ?? 0;
    if (micros.abs() >= Duration.microsecondsPerSecond) {
      throw const FormatException('Invalid timestamp fraction');
    }
    return DateTime.fromMicrosecondsSinceEpoch(
      seconds.microsecondsSinceEpoch + micros,
      isUtc: part['utc'] as bool? ?? false,
    );
  }

  DateTime? optional(String field, DateTime? seconds) =>
      seconds == null ? null : read(field, seconds);
}
