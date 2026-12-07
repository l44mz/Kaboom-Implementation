import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:kaboom_app/features/admin/controllers/admin_controller.dart';
import 'package:kaboom_app/features/admin/screens/admin_dashboard_screen.dart';
import 'package:kaboom_app/shared/controllers/language_controller.dart';

import 'helpers/fake_backend.dart';

Map<String, dynamic> product(String id, String name) => {
      'id': id,
      'name': name,
      'category': 'screen',
      'price': 60,
      'available': true,
      'stock': 0,
    };

/// Opens the dashboard on a screen [width] pixels wide, with 5 products.
Future<void> openDashboard(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final backend = FakeBackend()
    ..on('GET', '/admin/dashboard/stats',
        {'totalUsers': 12, 'sessionsToday': 5, 'robotsOnline': 2, 'storeProducts': 5})
    ..on('GET', '/admin/products', [
      for (var i = 1; i <= 5; i++) product('p$i', 'Design $i'),
    ])
    ..on('DELETE', '/admin/products/p1', null, status: 204);
  // The screen finds this one (same tag) instead of making its own.
  Get.put(AdminController(api: backend.client()), tag: 'dashboard');
  Get.put(LanguageController());

  await tester.pumpWidget(const GetMaterialApp(home: AdminDashboardScreen()));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(Get.reset);

  testWidgets('a wide screen shows the sidebar, not the side menu', (tester) async {
    await openDashboard(tester, 1200);

    expect(find.byKey(const ValueKey('admin-sidebar')), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(Drawer), findsNothing);
    expect(find.text('Back to app'), findsOneWidget);
    expect(find.text('12'), findsOneWidget); // Total users
  });

  testWidgets('Overview shows 3 recent products, Products shows them all', (tester) async {
    await openDashboard(tester, 1200);

    expect(find.text('Design 3'), findsOneWidget);
    expect(find.text('Design 4'), findsNothing);

    await tester.tap(find.text('See all products'));
    await tester.pumpAndSettle();

    expect(find.text('Add product'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Design 5'), 200);
    expect(find.text('Design 5'), findsOneWidget);
  });

  testWidgets('a narrow screen shows bottom tabs instead of the sidebar', (tester) async {
    // Under 800 px. (Tests draw letters as wide blocks, so a real 400 px
    // phone would overflow here even though it fits on a real phone.)
    await openDashboard(tester, 700);

    expect(find.byKey(const ValueKey('admin-sidebar')), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.byIcon(Icons.view_in_ar_outlined).last);
    await tester.pumpAndSettle();
    expect(find.text('Add product'), findsOneWidget);
  });

  testWidgets('Delete asks first, and Cancel keeps the product', (tester) async {
    await openDashboard(tester, 1200);

    await tester.tap(find.byTooltip('Delete product').first);
    await tester.pumpAndSettle();
    expect(find.text('Delete Design 1?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Design 1'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete product').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Design 1 deleted.'), findsOneWidget);
  });
}
