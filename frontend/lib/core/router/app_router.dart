import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/account/screens/account_screen.dart';
import '../../features/admin/models/product.dart';
import '../../features/admin/screens/add_product_screen.dart';
import '../../features/admin/screens/admin_dashboard_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/signup_screen.dart';
import '../../features/camera/screens/camera_test_screen.dart';
import '../../features/focus_mode/screens/focus_mode_screen.dart';
import '../../features/history/screens/history_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/robot/screens/robot_pairing_screen.dart';
import '../../features/session/models/focus_session.dart';
import '../../features/session/models/session_result.dart';
import '../../features/session/screens/focus_session_screen.dart';
import '../../features/session/screens/session_complete_screen.dart';
import '../../features/shop/screens/shop_screen.dart';
import '../../features/splash/screens/splash_screen.dart';
import 'page_transitions.dart';

class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const signUp = '/signup';
  static const home = '/home';
  static const session = '/session';
  static const sessionComplete = '/session/complete';
  static const shop = '/shop';
  static const robotPair = '/robot/pair';
  static const focusMode = '/focus-mode';
  static const cameraTest = '/focus-mode/camera-test';
  static const history = '/history';
  static const admin = '/admin';
  static const addProduct = '/admin/products/new';
  static const account = '/account';
}

/// Every app start goes through the splash first, even when the link already names a
/// page (e.g. reloading `https://<site>/#/signup`). The splash then opens that page.
String? splashFirst(BuildContext context, GoRouterState state) {
  if (SplashScreen.shown || state.matchedLocation == AppRoutes.splash) {
    return null;
  }
  return Uri(
    path: AppRoutes.splash,
    queryParameters: {'next': state.uri.toString()},
  ).toString();
}

final appRouter = GoRouter(
  // The app opens on the splash screen; it moves on to Sign Up by itself.
  initialLocation: AppRoutes.splash,
  redirect: splashFirst,
  routes: [
    GoRoute(
      path: AppRoutes.splash,
      // next = the page the app was opened on, shown after the splash.
      pageBuilder: (context, state) => fadeThroughPage(
        state,
        SplashScreen(next: state.uri.queryParameters['next']),
      ),
    ),
    GoRoute(
      path: AppRoutes.login,
      pageBuilder: (context, state) =>
          fadeThroughPage(state, const LoginScreen()),
    ),
    GoRoute(
      path: AppRoutes.signUp,
      pageBuilder: (context, state) =>
          fadeThroughPage(state, const SignUpScreen()),
    ),
    GoRoute(
      path: AppRoutes.home,
      pageBuilder: (context, state) =>
          fadeThroughPage(state, const HomeScreen()),
    ),
    GoRoute(
      path: AppRoutes.session,
      pageBuilder: (context, state) => fadeThroughPage(
        state,
        FocusSessionScreen(session: state.extra as FocusSession?),
      ),
    ),
    GoRoute(
      path: AppRoutes.sessionComplete,
      pageBuilder: (context, state) => fadeThroughPage(
        state,
        SessionCompleteScreen(result: state.extra as SessionResult?),
      ),
    ),
    GoRoute(
      path: AppRoutes.shop,
      pageBuilder: (context, state) =>
          fadeThroughPage(state, const ShopScreen()),
    ),
    GoRoute(
      path: AppRoutes.robotPair,
      pageBuilder: (context, state) =>
          fadeThroughPage(state, const RobotPairingScreen()),
    ),
    GoRoute(
      path: AppRoutes.focusMode,
      pageBuilder: (context, state) =>
          fadeThroughPage(state, const FocusModeScreen()),
    ),
    GoRoute(
      path: AppRoutes.cameraTest,
      pageBuilder: (context, state) =>
          fadeThroughPage(state, const CameraTestScreen()),
    ),
    GoRoute(
      path: AppRoutes.history,
      pageBuilder: (context, state) =>
          fadeThroughPage(state, const HistoryScreen()),
    ),
    GoRoute(
      path: AppRoutes.account,
      pageBuilder: (context, state) =>
          fadeThroughPage(state, const AccountScreen()),
    ),
    GoRoute(
      path: AppRoutes.admin,
      pageBuilder: (context, state) =>
          fadeThroughPage(state, const AdminDashboardScreen()),
    ),
    GoRoute(
      path: AppRoutes.addProduct,
      // extra = the product to edit, or null to add a new one
      pageBuilder: (context, state) => fadeThroughPage(
        state,
        AddProductScreen(product: state.extra as Product?),
      ),
    ),
  ],
);
