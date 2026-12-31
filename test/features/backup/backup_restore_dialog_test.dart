import 'package:ez_core/ez_core.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ezhednevnik_v2/src/features/backup/ui/widgets/backup_restore_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/backup_test_support.dart';

void main() {
  const empty =
      BackupRestoreData(memoryItems: [], shiftSchedules: [], accounts: []);
  final date = DateTime(2026);
  final full = BackupRestoreData(
    memoryItems: [
      memoryItem('private-note', date)
          .copyWith(imagePaths: const ['image_not_here.jpg'])
    ],
    shiftSchedules: [shiftSchedule('shift', date)],
    accounts: [account('private-account', date)],
    financeEntries: [financeEntry('fee', date)],
  );

  Future<void> showPreview(
      WidgetTester tester, BackupRestoreData data, double width, double scale,
      {BackupRestoreData current = empty}) async {
    await tester.binding.setSurfaceSize(Size(width, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ru'),
      supportedLocales: AppStrings.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Builder(
          builder: (context) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child:
                    BackupRestoreDialog(preview: BackupPreview(data, current)),
              )),
    ));
    await tester.pumpAndSettle();
  }

  for (final width in [320.0, 360.0, 600.0, 840.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets(
          'backup preview at $width scale $scale shows totals, no personal text',
          (tester) async {
        await showPreview(tester, full, width, scale);
        expect(find.text('Финансы'), findsOneWidget);
        expect(find.text('1'), findsNWidgets(4));
        expect(find.textContaining('private-'), findsNothing);
        expect(find.textContaining('Часть вложений'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('a partial media backup needs confirmation', (tester) async {
    await showPreview(tester, full, 320, 1.3);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    expect(find.byType(Checkbox), findsOneWidget);
  });

  for (final width in [320.0, 360.0, 600.0, 840.0]) {
    testWidgets(
        'older backup with other IDs at $width protects accounts and money',
        (tester) async {
      final partial = BackupRestoreData(
          memoryItems: const [],
          shiftSchedules: const [],
          accounts: [account('other-account', date)]);
      await showPreview(tester, partial, width, 2.0, current: full);
      expect(find.text('Финансы'), findsOneWidget);
      expect(find.text('Аккаунты'), findsNWidgets(2));
      expect(find.textContaining('private-'), findsNothing);
      expect(find.textContaining('other-account'), findsNothing);
      expect(find.textContaining('При замене удалятся'), findsOneWidget);
      FilledButton replace() =>
          tester.widget<FilledButton>(find.byType(FilledButton));
      expect(replace().onPressed, isNull);
      final checkbox = find.byType(Checkbox);
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox);
      await tester.pumpAndSettle();
      expect(replace().onPressed, isNotNull);
      await tester.tap(checkbox);
      await tester.pumpAndSettle();
      expect(replace().onPressed, isNull);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('unchanged records need no extra decision', (tester) async {
    final data = BackupRestoreData(
        memoryItems: const [],
        shiftSchedules: const [],
        accounts: full.accounts,
        financeEntries: full.financeEntries);
    await showPreview(tester, data, 320, 1.3, current: data);
    expect(find.byType(Checkbox), findsNothing);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull);
  });

  testWidgets('empty backup needs an explicit decision', (tester) async {
    await showPreview(tester, empty, 320, 1.3);
    FilledButton replace() =>
        tester.widget<FilledButton>(find.byType(FilledButton));
    expect(replace().onPressed, isNull);
    final checkbox = find.byType(Checkbox);
    await tester.ensureVisible(checkbox);
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    expect(replace().onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });
}
