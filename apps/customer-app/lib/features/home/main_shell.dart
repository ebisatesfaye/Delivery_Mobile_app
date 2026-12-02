import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/widgets/yeroo_components.dart';
import '../../core/yeroo_design_system.dart';
import '../cart/cart_provider.dart';
import '../checkout/checkout_screen.dart';
import '../orders/order_history_screen.dart';
import 'home_providers.dart';
import 'home_screen.dart';
import 'profile_tab.dart';

/// Fixed 4-tab bottom-nav shell — visible across authenticated top-level tabs.
class MainShell extends ConsumerWidget {
  const MainShell({super.key});

  static const List<Widget> _pages = [
    HomeScreen(),
    _CartTab(),
    OrderHistoryScreen(),
    ProfileTab(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(currentTabProvider);
    final cart = ref.watch(cartProvider);
    final itemCount = cart.totalItemCount;

    return Scaffold(
      body: IndexedStack(
        index: currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: YerooBottomNavBar(
        currentIndex: currentIndex,
        onTap: (idx) => ref.read(currentTabProvider.notifier).state = idx,
        items: [
          const YerooNavDestination(
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
            label: 'Home',
          ),
          YerooNavDestination(
            icon: Icons.shopping_cart_outlined,
            activeIcon: Icons.shopping_cart_rounded,
            label: 'Cart',
            badgeCount: itemCount,
          ),
          const YerooNavDestination(
            icon: Icons.assignment_outlined,
            activeIcon: Icons.assignment_rounded,
            label: 'Orders',
          ),
          const YerooNavDestination(
            icon: Icons.person_outline_rounded,
            activeIcon: Icons.person_rounded,
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _CartTab extends ConsumerWidget {
  const _CartTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final grouped = cart.groupedBySource;
    final formatter = NumberFormat('#,##0');

    return Scaffold(
      backgroundColor: YerooColors.white,
      appBar: AppBar(
        backgroundColor: YerooColors.richBlack,
        title: Text(
          'My Cart',
          style: YerooTypography.brandPrimary.copyWith(fontSize: 18),
        ),
        actions: [
          if (cart.items.isNotEmpty)
            TextButton(
              onPressed: () => ref.read(cartProvider.notifier).clearCart(),
              child: Text(
                'Clear',
                style: YerooTypography.buttonLabel.copyWith(
                  color: YerooColors.vividYellow,
                ),
              ),
            ),
        ],
      ),
      body: cart.items.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.shopping_cart_outlined,
                    size: 64,
                    color: YerooColors.mutedOnLight,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Your cart is empty',
                    style: YerooTypography.cardTitle.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Add meals or shopping products to see them here.',
                    style: YerooTypography.cardSubtitle,
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: grouped.entries.map((entry) {
                      final groupItems = entry.value;
                      final first = groupItems.first;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  first.sourceType == CartSourceType.restaurant
                                      ? Icons.restaurant_rounded
                                      : Icons.storefront_rounded,
                                  size: 16,
                                  color: YerooColors.richBlack,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    first.sourceName,
                                    style: YerooTypography.cardTitle.copyWith(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Text(
                                  'Delivery: ETB ${formatter.format(first.sourceDeliveryFee.round())}',
                                  style: YerooTypography.caption,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ...groupItems.map((item) {
                              final globalIndex = cart.items.indexOf(item);
                              final subtitleText = item.variant?.name ??
                                  (item.shopProduct?.brand.isNotEmpty == true
                                      ? item.shopProduct!.brand
                                      : null);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: YerooSurfaceCard(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(
                                            YerooRadius.md),
                                        child: Image.network(
                                          item.imageUrl,
                                          width: 56,
                                          height: 56,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              Container(
                                            width: 56,
                                            height: 56,
                                            color: YerooColors.richBlack,
                                            child: Icon(
                                              item.sourceType ==
                                                      CartSourceType.restaurant
                                                  ? Icons.restaurant_rounded
                                                  : Icons.shopping_bag_rounded,
                                              color: YerooColors.vividYellow,
                                              size: 22,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.displayName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: YerooTypography.cardTitle,
                                            ),
                                            if (subtitleText != null)
                                              Text(
                                                subtitleText,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style:
                                                    YerooTypography.cardSubtitle,
                                              ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'ETB ${formatter.format(item.totalPrice.round())}',
                                              style: YerooTypography.buttonLabel,
                                            ),
                                          ],
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          _QtyButton(
                                            icon: item.quantity == 1
                                                ? Icons.delete_outline_rounded
                                                : Icons.remove_rounded,
                                            onTap: () => ref
                                                .read(cartProvider.notifier)
                                                .updateQuantity(globalIndex,
                                                    item.quantity - 1),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                            ),
                                            child: Text(
                                              '${item.quantity}',
                                              style: YerooTypography.cardTitle,
                                            ),
                                          ),
                                          _QtyButton(
                                            icon: Icons.add_rounded,
                                            onTap: () => ref
                                                .read(cartProvider.notifier)
                                                .updateQuantity(globalIndex,
                                                    item.quantity + 1),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  decoration: const BoxDecoration(
                    color: YerooColors.white,
                    border: Border(
                      top: BorderSide(color: YerooColors.lightBorder),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Subtotal', style: YerooTypography.cardSubtitle),
                          Text(
                            'ETB ${formatter.format(cart.subtotal.round())}',
                            style: YerooTypography.cardTitle,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Delivery Fee',
                              style: YerooTypography.cardSubtitle),
                          Text(
                            'ETB ${formatter.format(cart.deliveryFee.round())}',
                            style: YerooTypography.cardTitle,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Total', style: YerooTypography.sectionTitle),
                          Text(
                            'ETB ${formatter.format(cart.total.round())}',
                            style: YerooTypography.sectionTitle,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      YerooPrimaryButton(
                        label:
                            'Checkout — ETB ${formatter.format(cart.total.round())}',
                        showArrow: true,
                        fullWidth: true,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        fontSize: 15,
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CheckoutScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _QtyButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: YerooColors.vividYellow,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: YerooColors.richBlack, size: 18),
      ),
    );
  }
}
