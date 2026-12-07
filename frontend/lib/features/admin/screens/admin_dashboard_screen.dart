import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/controllers/language_controller.dart';
import '../../../shared/widgets/app_drawer.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/error_view.dart';
import '../controllers/admin_controller.dart';
import '../models/product.dart';
import '../widgets/product_tile.dart';
import '../widgets/stat_card.dart';

/// The two pages of the dashboard.
enum AdminSection { overview, products }

/// The admin dashboard: a sidebar on the left (Overview, Products, Back to app,
/// Language, Log out) and the chosen page on the right.
/// On a narrow phone the sidebar turns into tabs at the bottom, and
/// Back to app / Language / Log out move into a "⋮" menu.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  /// This wide or wider: sidebar. Narrower: bottom tabs.
  static const sidebarFrom = 800.0;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  // Tag 'dashboard': the Add/Edit Product form opens ON TOP of this screen
  // with its own AdminController (tag 'form'), so the two must not share one.
  final _controller = Get.put(AdminController(), tag: 'dashboard');

  var _section = AdminSection.overview;

  @override
  void initState() {
    super.initState();
    _controller.loadAll(); // here, not in onInit(): the form doesn't need it
  }

  @override
  void dispose() {
    Get.delete<AdminController>(tag: 'dashboard');
    super.dispose();
  }

  void _show(AdminSection section) => setState(() => _section = section);

  /// Opens the form: empty to add, filled to edit [product].
  Future<void> _openForm([Product? product]) async {
    final saved = await context.push<bool>(AppRoutes.addProduct, extra: product);
    if (saved == true && mounted) {
      showAppSnackBar(
        context,
        (product == null ? 'Product added.' : 'Product updated.').tr,
      );
      _controller.loadAll();
    }
  }

  /// Visible ⇄ Hidden.
  Future<void> _toggle(Product product) async {
    final ok = await _controller.toggleAvailability(product);
    if (!mounted) return;
    if (ok) {
      showAppSnackBar(
        context,
        product.available
            ? '${product.name} is hidden.'
            : '${product.name} is visible.',
      );
    } else {
      showAppSnackBar(context, _controller.errorMessage.value ?? '', isError: true);
    }
  }

  /// Asks first, then deletes [product] for good.
  Future<void> _delete(Product product) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Delete @name?'.trParams({'name': product.name})),
        content: Text(
          "This removes it from the Store for good. You can't undo this.".tr,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text('Cancel'.tr),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.away),
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text('Delete'.tr),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;

    final ok = await _controller.deleteProduct(product);
    if (!mounted) return;
    if (ok) {
      showAppSnackBar(context, '@name deleted.'.trParams({'name': product.name}));
      _controller.loadAll(); // the "Store products" number changes too
    } else {
      showAppSnackBar(context, _controller.errorMessage.value ?? '', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide =
        MediaQuery.sizeOf(context).width >= AdminDashboardScreen.sidebarFrom;

    final page = SafeArea(
      child: RefreshIndicator(
        onRefresh: _controller.loadAll,
        child: _section == AdminSection.overview
            ? _OverviewPage(
                controller: _controller,
                onSeeAll: () => _show(AdminSection.products),
                onEdit: _openForm,
                onToggle: _toggle,
                onDelete: _delete,
                showMenu: !wide,
              )
            : _ProductsPage(
                controller: _controller,
                onAdd: () => _openForm(),
                onEdit: _openForm,
                onToggle: _toggle,
                onDelete: _delete,
                showMenu: !wide,
              ),
      ),
    );

    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            _Sidebar(selected: _section, onSelect: _show),
            const VerticalDivider(width: 1, color: AppColors.border),
            Expanded(child: page),
          ],
        ),
      );
    }

    return Scaffold(
      body: page,
      bottomNavigationBar: NavigationBar(
        backgroundColor: AppColors.surface,
        selectedIndex: _section.index,
        onDestinationSelected: (i) => _show(AdminSection.values[i]),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.space_dashboard_outlined),
            selectedIcon: const Icon(Icons.space_dashboard),
            label: 'Overview'.tr,
          ),
          NavigationDestination(
            icon: const Icon(Icons.view_in_ar_outlined),
            selectedIcon: const Icon(Icons.view_in_ar),
            label: 'Products'.tr,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sidebar (wide screens)
// ---------------------------------------------------------------------------

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.selected, required this.onSelect});

  final AdminSection selected;
  final ValueChanged<AdminSection> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('admin-sidebar'),
      width: 240,
      color: AppColors.surface,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsetsDirectional.fromSTEB(24, 28, 24, 4),
              child: Text(
                'KABOOM',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 28),
              child: Text(
                'Admin'.tr,
                style: const TextStyle(color: AppColors.textMuted),
              ),
            ),
            _SidebarItem(
              icon: Icons.space_dashboard_outlined,
              label: 'Overview'.tr,
              selected: selected == AdminSection.overview,
              onTap: () => onSelect(AdminSection.overview),
            ),
            _SidebarItem(
              icon: Icons.view_in_ar_outlined,
              label: 'Products'.tr,
              selected: selected == AdminSection.products,
              onTap: () => onSelect(AdminSection.products),
            ),
            const Spacer(),
            const Divider(color: AppColors.border),
            _SidebarItem(
              icon: Icons.home_outlined,
              label: 'Back to app'.tr,
              onTap: () => context.go(AppRoutes.home),
            ),
            _SidebarItem(
              icon: Icons.language,
              label: LanguageController.to.isArabic ? 'English' : 'العربية',
              onTap: () => LanguageController.to.toggle(),
            ),
            _SidebarItem(
              icon: Icons.logout,
              label: 'Log out'.tr,
              onTap: () => logOut(context),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.textPrimary : AppColors.textMuted;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: selected
            ? AppColors.primary.withValues(alpha: 0.25)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// On a phone (no sidebar): Back to app, Language and Log out sit in a "⋮" menu.
class _PhoneMenu extends StatelessWidget {
  const _PhoneMenu();

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'More'.tr,
      icon: const Icon(Icons.more_vert),
      onSelected: (choice) {
        switch (choice) {
          case 'home':
            context.go(AppRoutes.home);
          case 'language':
            LanguageController.to.toggle();
          case 'logout':
            logOut(context);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 'home', child: Text('Back to app'.tr)),
        PopupMenuItem(
          value: 'language',
          child: Text(LanguageController.to.isArabic ? 'English' : 'العربية'),
        ),
        PopupMenuItem(value: 'logout', child: Text('Log out'.tr)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Pages
// ---------------------------------------------------------------------------

/// Page title, its subtitle, and (on a phone) the "⋮" menu.
class _PageHeader extends StatelessWidget {
  const _PageHeader({
    required this.title,
    required this.subtitle,
    required this.showMenu,
  });

  final String title;
  final String subtitle;
  final bool showMenu;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w300,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        if (showMenu) const _PhoneMenu(),
      ],
    );
  }
}

class _OverviewPage extends StatelessWidget {
  const _OverviewPage({
    required this.controller,
    required this.onSeeAll,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
    required this.showMenu,
  });

  final AdminController controller;
  final VoidCallback onSeeAll;
  final ValueChanged<Product> onEdit;
  final ValueChanged<Product> onToggle;
  final ValueChanged<Product> onDelete;
  final bool showMenu;

  static const _robotColor = Color(0xFF5CC8F5);

  /// How many products the Overview shows before "See all products".
  /// (Products have no date, so these are simply the first few in the list.)
  static const recentCount = 3;

  /// 1248 → "1,248"; null (not loaded yet) → "–".
  static String _format(int? n) => n == null
      ? '–'
      : n.toString().replaceAllMapped(
            RegExp(r'\B(?=(\d{3})+(?!\d))'),
            (_) => ',',
          );

  @override
  Widget build(BuildContext context) {
    // Obx rebuilds this page when the numbers or products change.
    // Everything it watches must be read inside the () => ... below.
    return Obx(() {
      final stats = controller.stats.value;
      final recent = controller.products.take(recentCount).toList();

      return ListView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        children: [
          _PageHeader(
            title: 'Overview'.tr,
            subtitle: "Manage Sparky's store and users".tr,
            showMenu: showMenu,
          ),
          const SizedBox(height: 24),

          // 4 across on a wide screen, 2 across on a phone.
          LayoutBuilder(
            builder: (context, box) => GridView.count(
              crossAxisCount: box.maxWidth >= 700 ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 1.3,
              children: [
                StatCard(
                  icon: Icons.group_outlined,
                  value: _format(stats?.totalUsers),
                  label: 'Total users'.tr,
                ),
                StatCard(
                  icon: Icons.timer_outlined,
                  value: _format(stats?.sessionsToday),
                  label: 'Sessions today'.tr,
                ),
                StatCard(
                  icon: Icons.smart_toy_outlined,
                  value: _format(stats?.robotsOnline),
                  label: 'Robots online'.tr,
                  valueColor: _robotColor,
                ),
                StatCard(
                  icon: Icons.view_in_ar_outlined,
                  value: _format(stats?.storeProducts),
                  label: 'Store products'.tr,
                  valueColor: AppColors.coin,
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          Row(
            children: [
              Expanded(
                child: Text(
                  'Store products'.tr,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
              ),
              TextButton(onPressed: onSeeAll, child: Text('See all products'.tr)),
            ],
          ),
          const SizedBox(height: 12),
          _ProductList(
            loading: controller.isLoading.value,
            error: controller.errorMessage.value,
            nothingLoaded: controller.products.isEmpty,
            products: recent,
            onRetry: controller.loadAll,
            onEdit: onEdit,
            onToggle: onToggle,
            onDelete: onDelete,
          ),
        ],
      );
    });
  }
}

class _ProductsPage extends StatelessWidget {
  const _ProductsPage({
    required this.controller,
    required this.onAdd,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
    required this.showMenu,
  });

  final AdminController controller;
  final VoidCallback onAdd;
  final ValueChanged<Product> onEdit;
  final ValueChanged<Product> onToggle;
  final ValueChanged<Product> onDelete;
  final bool showMenu;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => ListView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        children: [
          _PageHeader(
            title: 'Products'.tr,
            subtitle: 'Everything in the Store, hidden ones too'.tr,
            showMenu: showMenu,
          ),
          const SizedBox(height: 20),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: Text('Add product'.tr),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
                textStyle:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _ProductList(
            loading: controller.isLoading.value,
            error: controller.errorMessage.value,
            nothingLoaded: controller.products.isEmpty,
            products: controller.products.toList(),
            onRetry: controller.loadAll,
            onEdit: onEdit,
            onToggle: onToggle,
            onDelete: onDelete,
          ),
        ],
      ),
    );
  }
}

/// The product cards, or loading / error / empty.
class _ProductList extends StatelessWidget {
  const _ProductList({
    required this.loading,
    required this.error,
    required this.nothingLoaded,
    required this.products,
    required this.onRetry,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });

  final bool loading;
  final String? error;
  final bool nothingLoaded;
  final List<Product> products;
  final Future<void> Function() onRetry;
  final ValueChanged<Product> onEdit;
  final ValueChanged<Product> onToggle;
  final ValueChanged<Product> onDelete;

  @override
  Widget build(BuildContext context) {
    if (loading && nothingLoaded) {
      return const Padding(
        padding: EdgeInsets.only(top: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (error != null && nothingLoaded) {
      return SizedBox(
        height: 240,
        child: ErrorView(message: error!, onRetry: onRetry),
      );
    }
    if (products.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Text(
          'No products yet. Tap "Add product" to create the first one.'.tr,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textMuted),
        ),
      );
    }
    return Column(
      children: [
        for (final p in products)
          ProductTile(
            product: p,
            onEdit: () => onEdit(p),
            onToggleVisibility: () => onToggle(p),
            onDelete: () => onDelete(p),
          ),
      ],
    );
  }
}
