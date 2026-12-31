import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/state/clock_provider.dart';

/// Refreshes after midnight, including when an open app resumes from sleep.
final calendarTodayProvider = Provider.autoDispose<DateTime>(
  (ref) => ref.watch(
    minuteProvider.select((now) => DateTime(now.year, now.month, now.day)),
  ),
);
