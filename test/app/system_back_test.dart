import 'package:ez_data/ez_data.dart';
import 'package:ez_design/src/components/page_motion/sheet_flight_painter.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ezhednevnik_v2/src/app/app.dart';
import 'package:ezhednevnik_v2/src/features/accounts/state/accounts_controller.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/state/memory_items_controller.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:ezhednevnik_v2/src/features/shift_schedules/state/shift_schedules_controller.dart';
import 'package:ezhednevnik_v2/src/features/shopping/state/shopping_lists_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/backup_test_support.dart' show FakeAccountRepository;
import '../support/widget_test_harness.dart';

/// Кнопка «Назад» самого телефона вешает листок обратно тем же полётом, что и
/// стрелка в шапке.
void main() {
  useTestEnvironment();

  final now = DateTime.now();
  for (final (tab, card) in const [
    ('top_accounts', 'account_card_mail'),
    ('bottom_shopping', 'shopping_card_food'),
    ('bottom_notes', 'memory_sticker_idea'),
  ]) {
    testWidgets('системная «Назад» из $card', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(testProviderScope(
        overrides: [
          securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
          memoryRepositoryProvider.overrideWithValue(
            EmptyMemoryRepository()
              ..savedItems = [
                MemoryItem(
                  id: 'idea',
                  type: MemoryType.note,
                  title: 'Мысль',
                  body: 'Мысль',
                  memoryDate: now,
                  isUndated: true,
                  createdAt: now,
                  updatedAt: now,
                ),
              ],
          ),
          accountRepositoryProvider.overrideWithValue(FakeAccountRepository([
            AccountItem(
              id: 'mail',
              serviceName: 'Почта',
              login: 'user',
              password: 'secret',
              createdAt: now,
              updatedAt: now,
            ),
          ])),
          shoppingListRepositoryProvider.overrideWithValue(_Shopping([
            ShoppingList(
              id: 'food',
              title: 'Продукты',
              createdAt: now,
              updatedAt: now,
              items: const [],
            ),
          ])),
          shiftScheduleRepositoryProvider
              .overrideWithValue(FakeShiftScheduleRepository()),
        ],
        child: const EzhednevnikV2App(),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey(tab)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey(card)).last);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Назад'), findsWidgets);

      await tester.binding.handlePopRoute();
      var flew = false;
      for (var i = 0; i < 12 && !flew; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        flew = find
            .byWidgetPredicate(
              (widget) =>
                  widget is CustomPaint && widget.painter is SheetFlightPainter,
            )
            .evaluate()
            .isNotEmpty;
      }
      expect(flew, isTrue);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Назад'), findsNothing);
      expect(find.byKey(ValueKey(card)), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }
}

class _Shopping implements ShoppingListRepository {
  _Shopping(this.lists);

  List<ShoppingList> lists;

  @override
  Future<List<ShoppingList>> loadLists() async => lists;

  @override
  Future<void> saveLists(List<ShoppingList> lists) async => this.lists = lists;
}
