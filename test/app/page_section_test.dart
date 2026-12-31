import 'package:ez_core/ez_core.dart';
import 'package:ezhednevnik_v2/src/navigation/active_panel.dart';
import 'package:ezhednevnik_v2/src/navigation/app_destinations.dart';
import 'package:ezhednevnik_v2/src/navigation/app_router.dart';
import 'package:ezhednevnik_v2/src/navigation/tool_destinations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  final strings = AppStrings(const Locale('ru'));
  final tools = toolDestinations(strings);
  final panels = appDestinations(strings).map((panel) => panel.id);

  Iterable<String> paths(List<RouteBase> routes) sync* {
    for (final route in routes) {
      if (route is GoRoute) yield route.path;
      yield* paths(route.routes);
    }
  }

  // Ничейная страница молча красится первым разделом, календарём.
  testWidgets('у каждой страницы есть свой раздел', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider);

    for (final path in paths(router.configuration.routes)) {
      if (path.startsWith('/tools/slot-')) continue;
      final location = Uri.parse(path.replaceAll(':id', 'x'));
      final tool = toolIdForLocation(location, tools);
      final panel = panelIdForLocation(location);
      expect(
        tool != null || panels.contains(panel),
        isTrue,
        reason: path,
      );
    }
  });

  test('аккаунт открывается внутри своего раздела', () {
    for (final path in ['/tools/accounts/new', '/tools/accounts/item/x']) {
      expect(toolIdForLocation(Uri.parse(path), tools), 'accounts');
    }
  });
}
