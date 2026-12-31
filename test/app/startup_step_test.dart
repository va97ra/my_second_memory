import 'dart:async';

import 'package:ezhednevnik_v2/src/app/startup_step.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final width in [320.0, 360.0, 600.0, 840.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('retries only the failed step, once, at $width / $scale',
          (tester) async {
        await tester.binding.setSurfaceSize(Size(width, 480));
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(() async {
          await tester.binding.setSurfaceSize(null);
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });
        var first = 0, attempts = 0, opened = 0;
        final pending = Completer<String>();
        Future<String> boot() async {
          await startupStep(() async => ++first);
          final result = await startupStep(() async {
            attempts++;
            if (attempts == 1) throw StateError('personal filename');
            if (attempts == 2) return pending.future;
            return 'ready';
          });
          opened++;
          return result;
        }

        final running = boot();
        await tester.pump();
        await tester.pumpAndSettle();
        expect(find.textContaining('personal'), findsNothing);
        expect(opened, 0);
        final retry = find.text('Повторить');
        expect(retry, findsOneWidget);
        await tester.ensureVisible(retry);
        await tester.pumpAndSettle();
        await tester.tap(retry);
        await tester.tap(retry);
        await tester.pump();
        expect(attempts, 2);
        expect(opened, 0);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        pending.completeError(StateError('still busy'));
        await tester.pump();
        await tester.pumpAndSettle();
        await tester.ensureVisible(retry);
        await tester.pumpAndSettle();
        await tester.tap(retry);
        await tester.pump();
        expect(await running, 'ready');
        expect([first, attempts, opened], [1, 3, 1]);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
