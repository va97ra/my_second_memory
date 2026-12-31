import 'package:ezhednevnik_v2/src/app/app.dart';
import 'package:ezhednevnik_v2/src/app/feel/channel_press_feedback.dart';
import 'package:ezhednevnik_v2/src/app/feel/press_feel_settings.dart';
import 'package:ezhednevnik_v2/src/app/feel/press_place.dart';
import 'package:ezhednevnik_v2/src/app/feel/press_sound.dart';
import 'package:ezhednevnik_v2/src/features/security/security.dart';
import 'package:ezhednevnik_v2/src/shared/ui/keycap_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/widget_test_harness.dart';

/// Страница «Нажатия»: у каждого места свой звук, а выключатель один на все.
void main() {
  useTestEnvironment();

  late List<String> played;

  setUp(() {
    played = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ChannelPressFeedback.channel, (call) async {
      if (call.method == 'play') {
        played.add((call.arguments as Map)['asset'] as String);
      }
      return null;
    });
  });

  Future<ProviderContainer> open(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(411, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(testProviderScope(
      overrides: [
        securityServiceProvider.overrideWithValue(UnlockedSecurityService()),
      ],
      child: const EzhednevnikV2App(),
    ));
    await tester.pumpAndSettle();
    await openTab(tester, 'settings');
    final row = find.byKey(const ValueKey('settings_presses'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byKey(const ValueKey('press_sound_on'))),
    );
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final target = find.byKey(ValueKey(key));
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('дням ставят свой звук, и остальные места его не слышат',
      (tester) async {
    final app = await open(tester);
    await tap(tester, 'press_place_day');
    played.clear();
    await tap(tester, 'press_sound_marimba');
    // Клавиша звучит тем, что на ней написано.
    expect(played, everyElement(contains('/marimba_')));
    expect(played, isNotEmpty);

    final sounds = app.read(pressSoundsProvider);
    expect(sounds[PressPlace.day], PressSound.marimba);
    expect(sounds[PressPlace.button], PressSound.soft);
    expect(
      (await SharedPreferences.getInstance()).getString('press_sound_day_v1'),
      'marimba',
    );
  });

  testWidgets('исходные звуки возвращаются одной кнопкой', (tester) async {
    final app = await open(tester);
    KeycapTile restore() =>
        tester.widget(find.byKey(const ValueKey('press_sounds_restore')));
    expect(restore().onTap, isNull);
    await app
        .read(pressSoundsProvider.notifier)
        .select(PressPlace.page, PressSound.off);
    await tester.pumpAndSettle();
    await tap(tester, 'press_sounds_restore');
    expect(app.read(pressSoundsProvider)[PressPlace.page], PressSound.page);
    expect(restore().onTap, isNull);
  });

  testWidgets('выключатель глушит всё, но выбранное не забывает',
      (tester) async {
    final app = await open(tester);
    await app
        .read(pressSoundsProvider.notifier)
        .select(PressPlace.button, PressSound.cup);
    await tap(tester, 'press_sound_on');
    played.clear();
    await tap(tester, 'press_place_day');
    expect(find.byKey(const ValueKey('press_sound_marimba')), findsNothing);
    expect(played, isEmpty);
    await tap(tester, 'press_sound_on');
    expect(app.read(pressSoundsProvider)[PressPlace.button], PressSound.cup);
  });
}
