import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ez_core/ez_core.dart';
import 'package:ez_data/ez_data.dart' show ErrorArea, ReminderAccess;
import '../shared/state/error_journal_provider.dart';
import 'settings_task.dart';
import 'reminder_session.dart';
import 'local_diary_operations.dart';
import '../navigation/app_router.dart';
import 'package:ez_design/ez_design.dart';
import '../features/security/security.dart';
import '../features/sync/sync.dart';
import '../platform/android/recents_privacy.dart';
import '../platform/windows/windows_desktop.dart';
import '../platform/windows/windows_phone_frame.dart';
import 'app_shell.dart';
import 'diary_operation_guard.dart';
import 'feel/press_feel_host.dart';
import 'theme/app_content_font_controller.dart';
import 'theme/app_theme_controller.dart';
import 'theme/app_theme_data_provider.dart';
import 'locale/app_locale_controller.dart';
import '../shared/state/notification_providers.dart';

final _canOpenNotification = Provider<bool>((ref) =>
    !ref.watch(settingsTaskProvider) &&
    !ref.watch(localDiaryOperationsProvider) &&
    ref.watch(securitySessionProvider.select((s) => s.canReadData)));

class EzhednevnikV2App extends ConsumerStatefulWidget {
  const EzhednevnikV2App({super.key});

  @override
  ConsumerState<EzhednevnikV2App> createState() => _EzhednevnikV2AppState();
}

class _EzhednevnikV2AppState extends ConsumerState<EzhednevnikV2App> {
  StreamSubscription<String>? _notificationSubscription;
  String? _pendingNotification;
  late final AppLifecycleListener _lifecycleObserver;
  late final ProviderSubscription<bool> _securityUnlockSubscription;

  @override
  void initState() {
    super.initState();
    ref.listenManual(
      securitySessionProvider.select((session) => session.privatePreview),
      (_, hidden) => unawaited(setPrivatePreview(hidden)),
      fireImmediately: true,
    );
    ref.listenManual(reminderSessionProvider, (_, next) {});
    _securityUnlockSubscription = ref.listenManual(
      securitySessionProvider.select((session) => session.canReadData),
      (_, available) {
        ref
            .read(syncControllerProvider.notifier)
            .localDataAvailabilityChanged(available);
      },
      fireImmediately: true,
    );
    _lifecycleObserver = AppLifecycleListener(
      onHide: () => ref.read(syncControllerProvider.notifier).appHidden(),
      onShow: () => ref.read(syncControllerProvider.notifier).appShown(),
      onResume: () {
        ref.read(syncControllerProvider.notifier).schedule(Duration.zero);
        unawaited(ref.read(reminderAccessProvider)?.refresh());
      },
    );
    ref.listenManual(_canOpenNotification, (_, available) {
      if (available && _pendingNotification != null) {
        scheduleMicrotask(_openPendingNotification);
      }
    });
    Future<void>.microtask(_initializeNotifications);
    Future<void>.microtask(() async {
      if (!mounted) return;
      try {
        await ref.read(syncControllerProvider.notifier).load();
      } catch (error, stack) {
        if (mounted) {
          ref.read(errorJournalProvider)?.capture(ErrorArea.sync, error, stack);
        }
        // Cloud synchronization is optional and must not block local startup.
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_attachWindowsDesktop());
    });
  }

  Future<void> _attachWindowsDesktop() async {
    if (!windowsDesktopPlatform.isSupported) return;
    final locale = ref.read(appLocaleControllerProvider);
    try {
      await windowsDesktopPlatform.attach(
        labels: _desktopLabels(locale),
        onLock: () async {
          ref.read(securitySessionProvider.notifier).lock();
        },
      );
    } catch (_) {
      // The notebook remains usable as a regular window when tray setup fails.
    }
  }

  WindowsDesktopLabels _desktopLabels(Locale locale) {
    final strings = AppStrings(locale);
    return WindowsDesktopLabels(
      appTitle: strings.appTitle,
      open: strings.trayOpen,
      lock: strings.trayLock,
      exit: strings.trayExit,
    );
  }

  Future<void> _updateWindowsDesktopLabels(Locale locale) async {
    try {
      await windowsDesktopPlatform.updateLabels(_desktopLabels(locale));
    } catch (_) {
      // A tray refresh failure must not affect the Flutter interface.
    }
  }

  Future<void> _initializeNotifications() async {
    if (!mounted) return;
    final journal = ref.read(errorJournalProvider);
    final notifications = ref.read(notificationServiceProvider);
    _notificationSubscription = notifications.openedItemIds.listen((itemId) {
      if (mounted) {
        _pendingNotification = itemId;
        _openPendingNotification();
      }
    },
        onError: (Object error, StackTrace stack) =>
            journal?.capture(ErrorArea.notifications, error, stack));
    try {
      await notifications.initialize();
    } catch (error, stack) {
      journal?.capture(ErrorArea.notifications, error, stack);
    }
  }

  /// Уведомление открывает запись без переворота листа: лист принадлежит
  /// оболочке, а сюда, выше маршрутов, она не дотягивается — и незачем.
  void _openPendingNotification() {
    final itemId = _pendingNotification;
    if (!mounted || itemId == null || !ref.read(_canOpenNotification)) return;
    _pendingNotification = null;
    final router = ref.read(appRouterProvider);
    router.go(itemId == ReminderAccess.settingsTarget
        ? '/settings/reminders'
        : '/memory/item/${Uri.encodeComponent(itemId)}');
  }

  @override
  void dispose() {
    _securityUnlockSubscription.close();
    _lifecycleObserver.dispose();
    _notificationSubscription?.cancel();
    unawaited(windowsDesktopPlatform.detach());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(appLocaleControllerProvider);
    ref.listen<Locale>(appLocaleControllerProvider, (previous, next) {
      if (windowsDesktopPlatform.isSupported && previous != next) {
        unawaited(_updateWindowsDesktopLabels(next));
      }
    });
    final themeStyle = ref.watch(appThemeControllerProvider);
    final contentFont = ref.watch(appContentFontControllerProvider);
    final brightness = brightnessOf(themeStyle);
    final baseTheme = ref.watch(appThemeDataProvider(themeStyle));
    final selectedTheme = baseTheme.copyWith(
      extensions: [
        ...baseTheme.extensions.values,
        AppContentTypography(contentFont),
      ],
    );

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppStrings.of(context).appTitle,
      theme: selectedTheme,
      darkTheme: selectedTheme,
      themeMode:
          brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
      locale: locale,
      supportedLocales: AppStrings.supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: ref.watch(appRouterProvider),
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final overlayStyle = SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor:
              AppSurfacePalette.of(context).navigationSurface,
          systemNavigationBarIconBrightness:
              isDark ? Brightness.light : Brightness.dark,
        );

        // Оболочка стоит выше навигатора: панели живут одни на всё
        // приложение, страницы приходят и уходят под ними, и переворот листа
        // достаётся только странице. Замок закрывает и панели тоже.
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: WindowsPhoneFrame(
            child: PressFeelHost(
              child: SecurityGate(
                child: DiaryOperationGuard(
                    child: AppShell(child: child ?? const SizedBox.shrink())),
              ),
            ),
          ),
        );
      },
    );
  }
}
