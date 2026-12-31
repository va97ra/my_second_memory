import 'package:ez_core/ez_core.dart';
import 'package:ezhednevnik_v2/src/features/backup/state/backup_file_rules.dart';
import 'package:ezhednevnik_v2/src/features/backup/ui/widgets/backup_download_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final name = backupFileName(DateTime(2026, 12, 30, 18, 40));
  for (final locale in AppStrings.supportedLocales) {
    final strings = AppStrings(locale);
    testWidgets('browser save requires confirmation at large text ($locale)',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
        locale: locale,
        supportedLocales: AppStrings.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.7)),
            child: child!),
        home: const Scaffold(body: Text('open')),
      ));
      await tester.pumpAndSettle();
      final context = tester.element(find.text('open'));
      for (final choice in [null, false, true]) {
        if (!context.mounted) fail('screen disposed');
        final result = confirmBackupDownload(context, name);
        await tester.pumpAndSettle();
        expect(find.textContaining(name), findsOneWidget);
        if (choice == null) {
          await tester.binding.handlePopRoute();
        } else {
          final button = find.text(choice
              ? strings.backupDownloadConfirmed
              : strings.backupDownloadDismiss);
          await tester.ensureVisible(button);
          await tester.tap(button);
        }
        await tester.pumpAndSettle();
        expect(await result, choice == true);
        expect(tester.takeException(), isNull);
      }
    });
  }
}
