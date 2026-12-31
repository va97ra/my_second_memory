import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/ui/widgets/memory_sticker_face.dart';
import 'package:ezhednevnik_v2/src/features/memory_items/ui/widgets/memory_sticker_strip.dart';
import 'package:ezhednevnik_v2/src/shared/ui/memory_card/sticker_paper.dart';
import 'package:ezhednevnik_v2/src/shared/ui/memory_card/memory_item_presentation.dart';
import '../support/widget_test_harness.dart';

void main() {
  useTestEnvironment();

  testWidgets('three-column card fits text photo and voice on a phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final now = DateTime(2026, 7, 10, 12, 30);
    final item = MemoryItem(
      id: 'media-card',
      type: MemoryType.note,
      title: 'Запись с фотографией и голосом',
      body: 'Запись с фотографией и голосом',
      voiceNotes: const [
        VoiceNote(reference: 'voice.m4a', durationSeconds: 42),
      ],
      imagePaths: const [pixelImageDataUrl, pixelImageDataUrl],
      remindAt: now,
      memoryDate: DateTime(2026, 7, 10),
      createdAt: now,
      updatedAt: now,
    );

    var opened = false;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      testProviderScope(
        child: MaterialApp(
          locale: const Locale('en'),
          home: Scaffold(
            body: SizedBox.square(
              dimension: 93,
              child: MemoryStickerFace(
                item: item,
                stamp: StickerStamp.dayAndTime,
                onOpen: () => opened = true,
                onAction: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.image_rounded), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
    expect(find.byIcon(Icons.notifications_active_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.image_rounded));
    await tester.pumpAndSettle();
    expect(opened, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('done record turns grey while waiting work keeps its colour',
      (tester) async {
    final now = DateTime(2026, 10, 1, 9);
    MemoryItem task(String id, MemoryStatus status) => MemoryItem(
          id: id,
          type: MemoryType.task,
          title: 'Замена счётчика $id',
          body: '',
          status: status,
          remindAt: now,
          memoryDate: DateTime(2026, 10, 1),
          createdAt: now,
          updatedAt: now,
        );

    await tester.pumpWidget(
      testProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                for (final item in [
                  task('done', MemoryStatus.done),
                  task('waiting', MemoryStatus.active),
                ])
                  SizedBox.square(
                    dimension: 120,
                    child: MemoryStickerFace(
                      key: ValueKey(item.id),
                      item: item,
                      stamp: StickerStamp.time,
                      onOpen: () {},
                      onAction: () {},
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Color accentOf(String id) => tester
        .widget<StickerPaper>(find.descendant(
            of: find.byKey(ValueKey(id)), matching: find.byType(StickerPaper)))
        .accent;
    expect(accentOf('done'), memoryDoneColor);

    Finder inside(String id, Finder matching) =>
        find.descendant(of: find.byKey(ValueKey(id)), matching: matching);
    Color paperOf(String id) =>
        tester.widget<PinnedSheet>(inside(id, find.byType(PinnedSheet))).paper;
    expect(paperOf('done'), isNot(paperOf('waiting')));
    expect(HSLColor.fromColor(paperOf('done')).saturation, lessThan(0.15));
    expect(inside('waiting', find.byIcon(Icons.check_rounded)), findsNothing);
    final bell = find.byIcon(Icons.notifications_active_rounded);
    expect(inside('done', bell), findsNothing);
    expect(inside('waiting', bell), findsOneWidget);
    final tick = tester.widget<Icon>(
      inside('done', find.byIcon(Icons.check_rounded)),
    );
    expect(HSLColor.fromColor(tick.color!).hue, inInclusiveRange(120, 160));
    expect(
      accentOf('waiting'),
      memoryTypeColor(const AppThemeColors(Brightness.light), MemoryType.task),
    );
    expect(tester.takeException(), isNull);
  });

  // Серый занят «выполненным»: вид записи, окрашенный в серое, читался бы
  // сделанным, ещё не начавшись. Так было с документом.
  test('no record type is grey', () {
    for (final brightness in Brightness.values) {
      final colors = AppThemeColors(brightness);
      for (final type in MemoryType.values) {
        final saturation =
            HSLColor.fromColor(memoryTypeColor(colors, type)).saturation;
        expect(saturation, greaterThan(0.4), reason: '$brightness $type');
      }
    }
  });
}
