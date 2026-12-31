import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'src/app/app.dart';
import 'src/app/startup_step.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'src/features/sync/sync.dart';
import 'src/shared/state/error_journal_provider.dart';
import 'src/platform/windows/windows_desktop.dart';
import 'src/platform/android/android_diagnostics.dart';
import 'src/app/theme/app_content_font_controller.dart';
import 'src/app/theme/app_theme_colors_controller.dart';
import 'src/app/theme/app_theme_controller.dart';
import 'src/app/provider_retry.dart';

Future<void> main(List<String> arguments) async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final journal = startDiagnostics(binding.platformDispatcher);
  // Каталог вложений читается один раз здесь: превью записи достаёт путь
  // синхронно, в самом build.
  await startupStep(MediaStorage.initialize, journal: journal);
  await startupStep(() => windowsDesktopPlatform.initialize(arguments),
      journal: journal);
  final preferences =
      await startupStep(SharedPreferences.getInstance, journal: journal);
  var syncConfig = SyncBackendConfig.fromEnvironment(
    useBundledDefaults: true,
  );
  debugPrint(
    'Synchronization startup: platform=$defaultTargetPlatform, '
    'configured=${syncConfig.isConfigured}',
  );
  if (syncConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: syncConfig.url,
        publishableKey: syncConfig.publishableKey,
      );
    } catch (error, stackTrace) {
      journal?.capture(ErrorArea.sync, error, stackTrace);
      syncConfig = const SyncBackendConfig(url: '', publishableKey: '');
    }
  }
  final initialStyle = AppThemeController.readInitialStyle(preferences);
  // Decode only what the first frame uses. The alternate notebook is warmed
  // once the current one is already visible.
  try {
    await NotebookAssets.preloadCurrent(
      dark: brightnessOf(initialStyle) == Brightness.dark,
    );
  } catch (error, stack) {
    journal?.capture(ErrorArea.startup, error, stack);
    // The notebook falls back to flat colour when a texture cannot load.
  }
  runApp(
    ProviderScope(
      retry: noProviderRetry,
      observers: [if (journal != null) JournalObserver(journal)],
      overrides: [
        syncBackendConfigProvider.overrideWithValue(syncConfig),
        if (journal != null) errorJournalProvider.overrideWithValue(journal),
        syncMutationObserverProvider.overrideWith(
          (ref) => ref.watch(appSyncMutationObserverProvider),
        ),
        appThemeControllerProvider.overrideWith(
          () => AppThemeController(preferences: preferences),
        ),
        appThemeColorsControllerProvider.overrideWith(
          () => AppThemeColorsController(preferences: preferences),
        ),
        appContentFontControllerProvider.overrideWith(
          () => AppContentFontController(preferences: preferences),
        ),
      ],
      child: const EzhednevnikV2App(),
    ),
  );
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(
      NotebookAssets.preloadDeferred(
        currentIsDark: brightnessOf(initialStyle) == Brightness.dark,
      ).catchError((Object error, StackTrace stack) {
        journal?.capture(ErrorArea.startup, error, stack);
      }),
    );
  });
}

/// Без явного флага оставляем штатные обработчики Flutter и платформы.
ErrorJournal? startDiagnostics(PlatformDispatcher dispatcher) {
  if (!diaryDiagnostics) return null;
  final journal = ErrorJournal();
  unawaited(collectAndroidFailures(journal));
  FlutterError.onError = (details) {
    journal.capture(ErrorArea.flutter, details.exception, details.stack);
    if (!kReleaseMode) FlutterError.presentError(details);
  };
  dispatcher.onError = (error, stack) {
    journal.capture(ErrorArea.platform, error, stack);
    // Не дублировать в системный лог исходное исключение с данными.
    return kReleaseMode;
  };
  return journal;
}
