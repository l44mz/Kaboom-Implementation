import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/controllers/user_controller.dart';
import '../../../shared/widgets/app_drawer.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/filter_pills.dart';
import '../../../shared/widgets/page_header.dart';
import '../controllers/shop_controller.dart';
import '../models/shop_item.dart';
import '../widgets/buy_item_dialog.dart';
import '../widgets/purchase_celebration.dart';
import '../widgets/shop_item_card.dart';

/// The Shop (Figma "Shop" and "Buy Confirmation").
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  // Get.put creates the controller and calls its onInit() (which loads the shop).
  final _controller = Get.put(ShopController(users: Get.find<UserController>()));

  @override
  void dispose() {
    // go_router closes this page, not GetX, so delete the controller ourselves.
    Get.delete<ShopController>();
    super.dispose();
  }

  /// Not owned → ask to buy. Owned → put on or take off.
  Future<void> _onTap(ShopItem item) async {
    if (item.owned) {
      final error = await _controller.toggleEquipped(item);
      if (!mounted) return;
      showAppSnackBar(
        context,
        error ?? (item.equipped ? '@name taken off.'.trParams({'name': item.name}) : 'Sparky is wearing @name!'.trParams({'name': item.name})),
        isError: error != null,
      );
      return;
    }

    final coins = _controller.coins;
    if (coins == null) return;

    final confirmed = await showBuyItemDialog(
      context,
      item: item,
      coins: coins,
      image: _controller.images[item.id],
    );
    if (!confirmed || !mounted) return;

    final error = await _controller.buy(item);
    if (!mounted) return;
    if (error != null) {
      showAppSnackBar(context, error, isError: true);
      return;
    }
    await showPurchaseCelebration(
      context,
      item: item,
      image: _controller.images[item.id],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Obx redraws when anything it reads changes: the items, the filter, loading,
    // errors, and the shared coins (_controller.coins reads users.user.value).
    // No Listenable.merge needed.
    return Obx(
      () => Scaffold(
        drawer: const AppDrawer(),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PageHeader(showCoins: true, coins: _controller.coins),
                Padding(
                  padding: EdgeInsets.fromLTRB(8, 4, 8, 16),
                  child: PageTitle('Shop'.tr),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: FilterPills<String>(
                    options: {for (final f in ShopItem.filters.entries) f.key: f.value.tr},
                    selected: _controller.filter.value,
                    onSelected: _controller.setFilter,
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(child: _buildBody()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_controller.isLoading.value && _controller.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_controller.errorMessage.value != null && _controller.items.isEmpty) {
      return ErrorView(message: _controller.errorMessage.value!, onRetry: _controller.load);
    }

    final items = _controller.visibleItems;
    if (items.isEmpty) {
      return Center(
        child: Text(
          'Nothing here yet. Check back soon!'.tr,
          style: TextStyle(color: AppColors.textMuted),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _controller.load,
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 0.92,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          // Its own Obx: the grid builds cards later (while scrolling), outside the
          // big Obx above, so the big one can't see these reads. This one redraws
          // the card when its spinner (busyItemId) or its picture (images) changes.
          return Obx(
            () => ShopItemCard(
              item: item,
              busy: _controller.busyItemId.value == item.id,
              image: _controller.images[item.id],
              onTap: () => _onTap(item),
            ),
          );
        },
      ),
    );
  }
}