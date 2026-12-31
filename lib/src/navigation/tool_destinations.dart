import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';

import 'app_destination.dart';

/// Быстрые инструменты верхней панели в порядке показа. Поиска здесь нет: у
/// ленты, записок и финансов своя лупа, и ищет она только на своей странице.
List<AppDestination> toolDestinations(AppStrings strings) => [
      AppDestination.route(
        id: 'calculator',
        icon: AppIcons.calculator,
        selectedIcon: AppIcons.calculatorSelected,
        label: strings.calculator,
        location: '/tools/calculator',
      ),
      AppDestination.route(
        id: 'finance',
        icon: AppIcons.finance,
        selectedIcon: AppIcons.financeSelected,
        label: strings.finance,
        location: '/tools/finance',
      ),
      AppDestination.route(
        id: 'converter',
        icon: AppIcons.converter,
        selectedIcon: AppIcons.converterSelected,
        label: strings.converter,
        location: '/tools/converter',
      ),
      AppDestination.route(
        id: 'accounts',
        icon: AppIcons.accounts,
        selectedIcon: AppIcons.accountsSelected,
        label: strings.accounts,
        location: '/tools/accounts',
      ),
    ];
