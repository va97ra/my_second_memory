import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/features/finance/finance.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:ezhednevnik_v2/src/features/security/state/protected_data_reload.dart';
import 'package:ezhednevnik_v2/src/features/tool_data/tool_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();

  testWidgets('reloadProtectedData reloads finance and tool data after PIN',
      (tester) async {
    final storage = TestLocalStorageScope();
    final date = DateTime.utc(2026, 8, 30);
    await storage.financeRepository.replaceAll([
      FinanceEntry(
        id: 'income',
        kind: FinanceEntryKind.income,
        amount: '500',
        currencyCode: 'RUB',
        category: 'Зарплата',
        occurredOn: date,
        createdAt: date,
        updatedAt: date,
      ),
    ]);
    await storage.toolDataRepository.replaceAll(ToolDataSnapshot(
      calculations: [
        SavedToolCalculation(
          id: 'calc',
          name: 'Расчёт',
          payload: const SavedConversionPayload(
            category: 'length',
            fromUnit: 'm',
            toUnit: 'cm',
            value: 2,
          ),
          createdAt: date,
          updatedAt: date,
        ),
      ],
    ));

    final cipher = AppCipher.fromKeyBytes(List<int>.filled(32, 3));
    addTearDown(cipher.destroy);

    late WidgetRef capturedRef;
    await tester.pumpWidget(
      testProviderScope(
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) {
              capturedRef = ref;
              ref.watch(financeControllerProvider);
              ref.watch(toolDataControllerProvider);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      capturedRef.read(financeControllerProvider).map((e) => e.id),
      ['income'],
    );
    expect(
      capturedRef
          .read(toolDataControllerProvider)
          .value
          ?.calculations
          .map((c) => c.id),
      ['calc'],
    );

    final migration = SecurityDataMigrationService(storage);
    final snapshot = await migration.snapshotEncryptedData(null);
    capturedRef.read(securitySessionProvider.notifier).state =
        SecuritySessionState(
      setupCompleted: true,
      hasPin: true,
      cipher: cipher,
    );

    await migration.encryptPlainData(cipher: cipher, snapshot: snapshot);
    reloadProtectedData(capturedRef);
    await tester.pumpAndSettle();

    expect(
      capturedRef.read(financeControllerProvider).map((e) => e.id),
      ['income'],
    );
    expect(
      capturedRef
          .read(toolDataControllerProvider)
          .value
          ?.calculations
          .map((c) => c.id),
      ['calc'],
    );
  });
}
