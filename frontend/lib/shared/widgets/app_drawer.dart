import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/storage/token_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../controllers/language_controller.dart';
import '../controllers/user_controller.dart';
import '../models/user.dart';

/// How long the menu takes to slide shut (Flutter's drawer closes in about 250 ms).
const menuCloseTime = Duration(milliseconds: 250);

/// Closes the menu first, then changes the page, so the two animations don't
/// play on top of each other (that felt jumpy).
Future<void> closeMenuThen(
  BuildContext context,
  void Function(GoRouter router) go,
) async {
  final router = GoRouter.of(context); // read it before the menu closes
  Navigator.of(context).pop();
  await Future<void>.delayed(menuCloseTime);
  go(router);
}

/// Forgets the login and goes back to Log In. Used by the menu and the admin dashboard.
Future<void> logOut(BuildContext context) async {
  await TokenStorage().clear();
  if (!context.mounted) return;
  if (Get.isRegistered<UserController>()) Get.find<UserController>().clear();
  context.go(AppRoutes.login);
}

/// The side menu (Figma "Menu Open").
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
   
    final users = Get.isRegistered<UserController>() ? Get.find<UserController>() : null;
    if (users == null) return _buildMenu(context, null);

    
    return Obx(() => _buildMenu(context, users.user.value));
  }

  Widget _buildMenu(BuildContext context, User? user) {
    return Drawer(
      backgroundColor: AppColors.surface,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DrawerHeader(user: user),
            // The menu items scroll if the window is short.
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: FilledButton.icon(
                      // Before: only closed the menu, so on any other page nothing happened.
                      // Now: close the menu and go Home, where you pick the time and start.
                      onPressed: () => closeMenuThen(
                        context,
                        (router) => router.go(AppRoutes.home),
                      ),
                      icon: const Icon(Icons.play_arrow_outlined),
                      label: Text('Start Session'.tr),
                      style: FilledButton.styleFrom(
                        // "start" = left in English, right in Arabic.
                        alignment: AlignmentDirectional.centerStart,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  _SectionLabel('FOCUS'.tr),
                  _MenuItem(
                    icon: Icons.history,
                    label: 'Session History'.tr,
                    route: AppRoutes.history,
                  ),
                  _SectionLabel('SPARKY'.tr),
                  _MenuItem(
                    icon: Icons.shopping_bag_outlined,
                    label: 'Store'.tr,
                    route: AppRoutes.shop,
                  ),
                  // Robot or phone camera. Connecting the robot is inside this screen.
                  _MenuItem(
                    icon: Icons.center_focus_strong_outlined,
                    label: 'Focus Mode'.tr,
                    route: AppRoutes.focusMode,
                  ),
                  _SectionLabel('ACCOUNT'.tr),
                  _MenuItem(
                    icon: Icons.person_outline,
                    label: 'My Account'.tr,
                    route: AppRoutes.account,
                  ),
                  if (user?.isAdmin ?? false) ...[
                    _SectionLabel('ADMIN'.tr),
                    _MenuItem(
                      icon: Icons.dashboard_outlined,
                      label: 'Admin Dashboard'.tr,
                      route: AppRoutes.admin,
                    ),
                  ],
                ],
              ),
            ),
            const Divider(color: AppColors.border),
            // English <-> Arabic. The whole app changes at once (and turns right-to-left).
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: const Icon(Icons.language, color: AppColors.textMuted),
              title: Text('Language'.tr),
              trailing: Text(
                LanguageController.to.isArabic ? 'English' : 'العربية',
                style: const TextStyle(color: AppColors.secondary, fontWeight: FontWeight.w600),
              ),
              onTap: () => LanguageController.to.toggle(),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: const Icon(Icons.logout, color: AppColors.textMuted),
              title: Text('Log out'.tr),
              onTap: () => _logout(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _logout(BuildContext context) => logOut(context);
}

/// Avatar, greeting and coin balance at the top of the menu.
class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({this.user});

  final User? user;

  @override
  Widget build(BuildContext context) {
    final name = user?.name ?? 'there'.tr;
    final coins = user?.coins;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.primary,
            child: Icon(Icons.person_outline, color: AppColors.textPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hi @name!'.trParams({'name': name}),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.circle, size: 10, color: AppColors.coin),
                    const SizedBox(width: 6),
                    Text(
                      coins == null ? '-- coins'.tr : '@coins coins'.trParams({'coins': '$coins'}),
                      style: AppTheme.numberStyle.copyWith(
                        fontSize: 12,
                        color: AppColors.coin,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 20, 24, 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}

/// One menu row that closes the menu and opens a screen.
class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.route,
  });

  final IconData icon;
  final String label;
  final String route;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      leading: Icon(icon, color: AppColors.textMuted),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
      onTap: () => closeMenuThen(context, (router) => router.push(route)),
    );
  }
}