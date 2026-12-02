import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/widgets/yeroo_components.dart';
import '../cart/cart_provider.dart';
import 'home_providers.dart';

/// Shared fixed 4-tab Yeroo bottom navigation bar for subpages
/// (Restaurant Menu, Shopping, etc.) matching the Home shell navigation.
class YerooSharedBottomNav extends ConsumerWidget {
  final int activeIndex;
  final bool popToShellOnTap;

  const YerooSharedBottomNav({
    super.key,
    this.activeIndex = 0,
    this.popToShellOnTap = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final itemCount = cart.totalItemCount;

    return YerooBottomNavBar(
      currentIndex: activeIndex,
      onTap: (idx) {
        ref.read(currentTabProvider.notifier).state = idx;
        if (popToShellOnTap && Navigator.of(context).canPop()) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      },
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
    );
  }
}
