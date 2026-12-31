import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/app/app.dart';
import 'package:ezhednevnik_v2/src/features/calendar/ui/widgets/day_timeline.dart';
import 'package:ezhednevnik_v2/src/features/calendar/ui/widgets/day_timeline_card.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/memory_items.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();

  testWidgets('после редактора шкала стоит там же, где её оставили',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    final repository = EmptyMemoryRepository()
      ..savedItems = [
        MemoryItem(
          id: 'early',
          title: 'Раннее дело',
          type: MemoryType.task,
          memoryDate: day,
          createdAt: day,
          updatedAt: day,
          timeMinutes: 9 * 60,
          endMinutes: 10 * 60,
        ),
      ];
    await tester.pumpWidget(testProviderScope(
      overrides: [
        securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
        memoryRepositoryProvider.overrideWithValue(repository),
      ],
      child: const EzhednevnikV2App(),
    ));
    await tester.pumpAndSettle();
    await openTab(tester, 'calendar');
    final key = DateFormat('yyyy-MM-dd').format(day);
    await tester.tap(find.byKey(ValueKey('calendar_day_$key')));
    await tester.pumpAndSettle();

    double scrolled() => tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(DayTimeline),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .pixels;
    await tester.drag(find.byType(DayTimeline), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(find.byType(DayTimeline)));
    await tester.pumpAndSettle();
    final left = scrolled();

    await tester.tap(find.byType(DayTimelineCard).last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('record_editor_text')),
      'Позднее дело',
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(repository.savedItems, hasLength(2));
    expect(scrolled(), left);
    expect(find.text('Позднее дело').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
