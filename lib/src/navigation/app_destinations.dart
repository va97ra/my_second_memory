import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';

import 'app_destination.dart';

/// Пункты нижней панели в порядке показа.
///
/// Единственное место, где описано, из чего состоит панель. Порядок здесь —
/// это порядок на экране; индексы веток заданы явно, поэтому вставка пункта в
/// середину ничего не сдвигает.
List<AppDestination> appDestinations(AppStrings strings) => [
      AppDestination.branch(
        id: 'calendar',
        icon: AppIcons.calendar,
        selectedIcon: AppIcons.calendarSelected,
        label: strings.calendar,
        location: '/calendar',
        branchIndex: 0,
      ),
      AppDestination.branch(
        id: 'feed',
        icon: AppIcons.feed,
        selectedIcon: AppIcons.feedSelected,
        label: strings.feed,
        location: '/',
        branchIndex: 1,
      ),
      AppDestination.branch(
        id: 'notes',
        icon: AppIcons.notes,
        selectedIcon: AppIcons.notesSelected,
        label: strings.notes,
        location: '/notes',
        branchIndex: 2,
      ),
      AppDestination.branch(
        id: 'shopping',
        icon: AppIcons.shopping,
        selectedIcon: AppIcons.shoppingSelected,
        label: strings.shopping,
        location: '/shopping',
        branchIndex: 3,
      ),
      AppDestination.branch(
        id: 'settings',
        icon: AppIcons.settings,
        selectedIcon: AppIcons.settingsSelected,
        label: strings.settings,
        location: '/settings',
        branchIndex: 4,
      ),
    ];
