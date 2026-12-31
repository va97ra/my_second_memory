import 'package:ez_design/ez_design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/accounts/accounts.dart';
import '../features/backup/backup.dart';
import '../features/calendar/calendar.dart';
import '../features/home_feed/home_feed.dart';
import '../features/memory_items/memory_items.dart';
import '../features/notes/notes.dart';
import '../features/security/security.dart';
import '../features/settings/settings.dart';
import '../features/sync/sync.dart';
import '../features/shift_schedules/shift_schedules.dart';
import '../features/shopping/shopping.dart';
import '../features/calculator/calculator.dart';
import '../features/finance/finance.dart';
import '../features/converter/converter.dart';
import '../features/tool_slots/tool_slots.dart';
import 'page_route.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/calendar',
    routes: [
      StatefulShellRoute.indexedStack(
        // Вкладки меняют страницу тем же переходом, что и всё остальное: без
        // него оболочка въезжала переходом Android по умолчанию, долгим и
        // своим, и страница, с которой ушли, рисовалась под ней всё это время.
        // «Назад» перехватывают страницы вкладок, оболочке перехватывать
        // нечего.
        pageBuilder: (context, state, navigationShell) => appPage(
          context: context,
          state: state,
          interceptBack: false,
          child: navigationShell,
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/calendar',
                pageBuilder: (context, state) => appPage(
                  context: context,
                  state: state,
                  child: const CalendarScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                pageBuilder: (context, state) => appPage(
                  context: context,
                  state: state,
                  child: const HomeFeedScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/notes',
                pageBuilder: (context, state) => appPage(
                  context: context,
                  state: state,
                  child: const NotesScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/shopping',
                pageBuilder: (context, state) => appPage(
                  context: context,
                  state: state,
                  child: const ShoppingScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                pageBuilder: (context, state) => appPage(
                  context: context,
                  state: state,
                  child: const SettingsScreen(),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/tools/calculator',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          animateRoute: false,
          child: const CalculatorScreen(),
        ),
      ),
      GoRoute(
        path: '/tools/finance',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          animateRoute: false,
          child: const FinanceScreen(),
        ),
      ),
      GoRoute(
        path: '/tools/finance/budget/:id',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          backFallback: '/tools/finance',
          child: FinanceBudgetScreen(budgetId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/tools/converter',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          animateRoute: false,
          child: const ConverterScreen(),
        ),
      ),
      GoRoute(
        path: '/tools/accounts',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          animateRoute: false,
          child: const AccountsScreen(),
        ),
      ),
      GoRoute(
        path: '/tools/slot-one',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          animateRoute: false,
          child: const EmptyToolScreen(),
        ),
      ),
      GoRoute(
        path: '/tools/slot-two',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          animateRoute: false,
          child: const EmptyToolScreen(),
        ),
      ),
      GoRoute(
        path: '/memory',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          backFallback: '/settings',
          child: const MemoryLibraryScreen(),
        ),
      ),
      GoRoute(
        path: '/memory/item/:id',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          interceptBack: false,
          child: MemoryItemDetailScreen(
            itemId: state.pathParameters['id'] ?? '',
            newlyCreated: state.uri.queryParameters['new'] == '1',
          ),
        ),
      ),
      GoRoute(
        path: '/memory/new',
        pageBuilder: (context, state) {
          final rawDate = state.uri.queryParameters['date'];
          final date = rawDate == null
              ? DateTime.now()
              : DateTime.tryParse(rawDate) ?? DateTime.now();
          final query = state.uri.queryParameters;
          return appPage(
            context: context,
            state: state,
            interceptBack: false,
            child: MemoryItemDetailScreen(
              initialDate: DateTime(date.year, date.month, date.day),
              // Рамка со шкалы дня приносит готовый отрезок в минутах.
              initialTimeMinutes: int.tryParse(query['from'] ?? ''),
              initialEndMinutes: int.tryParse(query['to'] ?? ''),
            ),
          );
        },
      ),
      GoRoute(
        path: '/shopping/new',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          child: const ShoppingEditorScreen(),
        ),
      ),
      GoRoute(
        path: '/shopping/item/:id',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          child: ShoppingEditorScreen(listId: state.pathParameters['id']),
        ),
      ),
      GoRoute(
        path: '/tools/accounts/new',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          child: const AccountEditorScreen(),
        ),
      ),
      GoRoute(
        path: '/tools/accounts/item/:id',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          child: AccountEditorScreen(accountId: state.pathParameters['id']),
        ),
      ),
      GoRoute(
        path: '/memory/note/new',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          interceptBack: false,
          child: const MemoryItemDetailScreen(createUndated: true),
        ),
      ),
      GoRoute(
        path: '/calendar/preferences',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          backFallback: '/settings',
          child: const ProductionPreferencesScreen(),
        ),
      ),
      GoRoute(
        path: '/calendar/day',
        pageBuilder: (context, state) {
          final rawDate = state.uri.queryParameters['date'];
          final date = rawDate == null
              ? DateTime.now()
              : DateTime.tryParse(rawDate) ?? DateTime.now();
          return appPage(
            context: context,
            state: state,
            backFallback: '/calendar',
            child: CalendarDayPages(
              date: DateTime(date.year, date.month, date.day),
            ),
          );
        },
      ),
      GoRoute(
        path: '/calendar/holidays',
        pageBuilder: (context, state) {
          final rawDate = state.uri.queryParameters['date'];
          final date = rawDate == null
              ? DateTime.now()
              : DateTime.tryParse(rawDate) ?? DateTime.now();
          return appPage(
            context: context,
            state: state,
            backFallback: _calendarDayLocation(date),
            child: HolidayDetailScreen(
              date: DateTime(date.year, date.month, date.day),
            ),
          );
        },
      ),
      GoRoute(
        path: '/settings/reminders',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          backFallback: '/settings',
          child: const ReminderSettingsScreen(),
        ),
      ),
      GoRoute(
        path: '/settings/shifts',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          backFallback: '/settings',
          child: const ShiftSchedulesScreen(),
        ),
      ),
      GoRoute(
        path: '/settings/shifts/new',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          backFallback: '/settings/shifts',
          child: const ShiftScheduleEditorScreen(),
        ),
      ),
      GoRoute(
        path: '/settings/shifts/item/:id',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          backFallback: '/settings/shifts',
          child: ShiftScheduleEditorScreen(
            scheduleId: state.pathParameters['id'],
          ),
        ),
      ),
      GoRoute(
        path: '/settings/theme/:style',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          backFallback: '/settings',
          child: ThemeScreen(
            style: AppThemeStyle.fromStorage(state.pathParameters['style']) ??
                AppThemeStyle.notebookLight,
          ),
        ),
      ),
      GoRoute(
        path: '/settings/presses',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          backFallback: '/settings',
          child: const PressesScreen(),
        ),
      ),
      GoRoute(
        path: '/settings/backup',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          backFallback: '/settings',
          child: const BackupScreen(),
        ),
      ),
      GoRoute(
        path: '/settings/sync',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          backFallback: '/settings',
          child: const SyncScreen(),
        ),
      ),
      GoRoute(
        path: '/security',
        pageBuilder: (context, state) => appPage(
          context: context,
          state: state,
          backFallback: '/settings',
          child: const SecurityScreen(),
        ),
      ),
    ],
  );
});

String _calendarDayLocation(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '/calendar/day?date=${date.year}-$month-$day';
}
