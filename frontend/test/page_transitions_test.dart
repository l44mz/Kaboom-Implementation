import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kaboom_app/core/router/app_router.dart';
import 'package:kaboom_app/core/router/page_transitions.dart';
import 'package:kaboom_app/shared/widgets/app_drawer.dart';

/// A small router with two plain pages, both using the app's transition.
GoRouter twoPages({Widget? drawer}) => GoRouter(
      initialLocation: '/a',
      routes: [
        GoRoute(
          path: '/a',
          pageBuilder: (context, state) => fadeThroughPage(
            state,
            Scaffold(
              drawer: drawer,
              body: const Center(child: Text('Page A')),
            ),
          ),
        ),
        GoRoute(
          path: '/b',
          pageBuilder: (context, state) =>
              fadeThroughPage(state, const Scaffold(body: Center(child: Text('Page B')))),
        ),
      ],
    );

/// How see-through the nearest fade above [text] is right now (1 = fully shown).
double opacityOf(WidgetTester tester, String text) {
  final fades = tester.widgetList<FadeTransition>(
    find.ancestor(of: find.text(text), matching: find.byType(FadeTransition)),
  );
  return fades.fold(1.0, (o, f) => o * f.opacity.value);
}

void main() {
  test('every app page uses the fade-through transition', () {
    for (final route in appRouter.configuration.routes.whereType<GoRoute>()) {
      expect(route.pageBuilder, isNotNull, reason: '${route.path} has no pageBuilder');
      expect(route.builder, isNull, reason: '${route.path} still uses the default');
    }
  });

  testWidgets('a new page fades in over about 300 ms', (tester) async {
    final router = twoPages();
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    router.push('/b');
    await tester.pump(); // the first frame of the change
    await tester.pump(const Duration(milliseconds: 100));
    final half = opacityOf(tester, 'Page B');
    expect(half, greaterThan(0));
    expect(half, lessThan(1));

    await tester.pump(pageEnterDuration);
    expect(opacityOf(tester, 'Page B'), 1);
  });

  testWidgets('the menu closes first, then the page changes', (tester) async {
    final router = twoPages(
      drawer: Builder(
        builder: (context) => Drawer(
          child: TextButton(
            onPressed: () => closeMenuThen(context, (r) => r.push('/b')),
            child: const Text('Go to B'),
          ),
        ),
      ),
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    final scaffold = tester.state<ScaffoldState>(find.byType(Scaffold).first);
    scaffold.openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Go to B'));
    await tester.pump(const Duration(milliseconds: 100));

    // Still closing the menu: page B has not started yet.
    expect(find.text('Page B'), findsNothing);

    await tester.pumpAndSettle();
    expect(find.text('Page B'), findsOneWidget);
    expect(scaffold.isDrawerOpen, isFalse);
  });
}
