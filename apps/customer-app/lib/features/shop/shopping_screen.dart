import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/location_service.dart';
import '../../core/widgets/yeroo_components.dart';
import '../../core/yeroo_design_system.dart';
import '../auth/auth_provider.dart';
import '../cart/cart_provider.dart';
import '../home/home_providers.dart';
import '../home/home_widgets.dart';
import '../home/shared_bottom_nav.dart';
import 'shop_model.dart';
import 'shop_providers.dart';

class ShoppingScreen extends ConsumerStatefulWidget {
  const ShoppingScreen({super.key});

  @override
  ConsumerState<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends ConsumerState<ShoppingScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  bool _isProfileMenuOpen = false;
  bool _showAllProductsModal = false;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      ref.read(shopSearchQueryProvider.notifier).state = val.trim();
    });
  }

  void _submitSearch() {
    _searchDebounce?.cancel();
    ref.read(shopSearchQueryProvider.notifier).state = _searchController.text
        .trim();
    FocusScope.of(context).unfocus();
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    ref.read(shopSearchQueryProvider.notifier).state = '';
    setState(() {});
  }

  String _trackingStatusText(AsyncValue<CustomerLocation> locationAsync) {
    return locationAsync.when(
      data: (loc) {
        switch (loc.trackingStatus) {
          case LocationTrackingStatus.gpsActive:
            return 'Tracking your location...';
          case LocationTrackingStatus.serviceDisabled:
            return 'Turn on device location';
          case LocationTrackingStatus.permissionDenied:
            return 'Location access required';
        }
      },
      loading: () => 'Tracking your location...',
      error: (_, __) => 'Location access required',
    );
  }

  IconData _categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'all':
        return Icons.shopping_bag_rounded;
      case 'electronics':
        return Icons.smartphone_rounded;
      case 'fashion':
        return Icons.checkroom_rounded;
      case 'home & kitchen':
        return Icons.home_rounded;
      case 'beauty':
        return Icons.spa_rounded;
      case 'more':
        return Icons.more_horiz_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  void _addProductToCart(ShopProductModel product, {int quantity = 1}) {
    ref
        .read(cartProvider.notifier)
        .addProductToCart(product, quantity: quantity);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: YerooColors.richBlack,
        behavior: SnackBarBehavior.floating,
        content: Text(
          '${product.name} added to cart',
          style: const TextStyle(
            color: YerooColors.vividYellow,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  void _showProductDetailSheet(ShopProductModel product) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ShopProductDetailSheet(
        product: product,
        onAddToCart: (qty) => _addProductToCart(product, quantity: qty),
      ),
    );
  }

  void _showAllProductsSheet(List<ShopProductModel> products) {
    if (_showAllProductsModal) return;
    _showAllProductsModal = true;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: YerooColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(YerooRadius.xxl),
        ),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.82,
          maxChildSize: 0.94,
          minChildSize: 0.50,
          builder: (_, scrollController) {
            return Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: YerooColors.lightBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                  child: YerooSectionHeader(
                    title: 'All Products (${products.length})',
                  ),
                ),
                Expanded(
                  child: GridView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: products.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.68,
                        ),
                    itemBuilder: (_, idx) {
                      final product = products[idx];
                      return YerooProductCard(
                        name: product.name,
                        description: product.description,
                        price: product.price,
                        rating: product.rating,
                        imageUrl: product.imageUrl,
                        onCardTap: () {
                          Navigator.pop(ctx);
                          _showProductDetailSheet(product);
                        },
                        onAddToCartTap: () => _addProductToCart(product),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    ).whenComplete(() => _showAllProductsModal = false);
  }

  @override
  Widget build(BuildContext context) {
    final locationAsync = ref.watch(customerLocationProvider);
    final bannersAsync = ref.watch(shoppingBannersProvider);
    final categoriesAsync = ref.watch(shopCategoriesProvider);
    final selectedCategory = ref.watch(selectedShopCategoryProvider);
    final productsAsync = ref.watch(shopProductsProvider);
    final searchQuery = ref.watch(shopSearchQueryProvider);
    final authState = ref.watch(authProvider);

    final user = authState.user;
    final fullName = (user?['name'] as String? ?? 'Yeroo Customer').trim();
    final phone = (user?['phone'] as String? ?? '').trim();
    final topPadding = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: YerooColors.white,
        bottomNavigationBar: const YerooSharedBottomNav(activeIndex: 0),
        body: Stack(
          children: [
            Column(
              children: [
                // A. Branded Dark Header (static vivid yellow location icon, no cart icon)
                YerooAppHeader(
                  showBackButton: true,
                  showLocationDetails: true,
                  areaName: locationAsync.valueOrNull?.areaName ?? 'Nekemte',
                  locationStatusText: _trackingStatusText(locationAsync),
                  onLocationTap: () {
                    setState(() => _isProfileMenuOpen = false);
                    showLocationPickerSheet(context, ref);
                  },
                  onProfileTap: () {
                    setState(() => _isProfileMenuOpen = !_isProfileMenuOpen);
                  },
                ),

                // Main Scrollable Body
                Expanded(
                  child: RefreshIndicator(
                    color: YerooColors.richBlack,
                    backgroundColor: YerooColors.vividYellow,
                    onRefresh: () async {
                      ref.invalidate(shoppingBannersProvider);
                      ref.invalidate(shopCategoriesProvider);
                      ref.invalidate(shopProductsProvider);
                    },
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        // B. Shopping Promotional Banner Carousel
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: bannersAsync.when(
                              data: (banners) {
                                final items = banners
                                    .map((b) => b.toBannerItem())
                                    .toList();
                                return YerooPromoCarousel(
                                  banners: items,
                                  viewportFraction: 0.92,
                                  height: 168,
                                  onBannerTap: (banner) {
                                    if (banner.targetType == 'SHOP_CATEGORY' &&
                                        banner.targetId != null &&
                                        banner.targetId!.isNotEmpty) {
                                      ref
                                              .read(
                                                selectedShopCategoryProvider
                                                    .notifier,
                                              )
                                              .state =
                                          banner.targetId!;
                                    }
                                  },
                                );
                              },
                              loading: () => Container(
                                height: 168,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                decoration: BoxDecoration(
                                  color: YerooColors.richBlack,
                                  borderRadius: BorderRadius.circular(
                                    YerooRadius.xl,
                                  ),
                                ),
                                child: const Center(
                                  child: CircularProgressIndicator(
                                    color: YerooColors.vividYellow,
                                  ),
                                ),
                              ),
                              error: (_, __) => const SizedBox.shrink(),
                            ),
                          ),
                        ),

                        // C. Product Search Bar
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                            child: YerooSearchField(
                              controller: _searchController,
                              hintText: 'Search for products...',
                              showTrailingSearchCircle: false,
                              showBorder: true,
                              height: 50,
                              onChanged: _onSearchChanged,
                              onSearchTap: _submitSearch,
                              onClear: _clearSearch,
                            ),
                          ),
                        ),

                        // D. Horizontal Product Category Shortcuts
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height: 86,
                            child: categoriesAsync.when(
                              data: (categories) => ListView.separated(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                itemCount: categories.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 10),
                                itemBuilder: (_, idx) {
                                  final cat = categories[idx];
                                  final selected = cat == selectedCategory;
                                  return YerooCategoryCard(
                                    label: cat,
                                    width: 76,
                                    selected: selected,
                                    icon: Icon(
                                      _categoryIcon(cat),
                                      color: YerooColors.richBlack,
                                      size: 24,
                                    ),
                                    onTap: () {
                                      ref
                                              .read(
                                                selectedShopCategoryProvider
                                                    .notifier,
                                              )
                                              .state =
                                          cat;
                                    },
                                  );
                                },
                              ),
                              loading: () => const SizedBox.shrink(),
                              error: (_, __) => const SizedBox.shrink(),
                            ),
                          ),
                        ),

                        // E. Popular Products Section Header
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
                            child: YerooSectionHeader(
                              title: searchQuery.isNotEmpty
                                  ? 'Search Results'
                                  : (selectedCategory == 'All'
                                        ? 'Popular Products'
                                        : '$selectedCategory Products'),
                              actionLabel: 'See All',
                              onActionTap:
                                  productsAsync.valueOrNull != null &&
                                      productsAsync.valueOrNull!.isNotEmpty
                                  ? () => _showAllProductsSheet(
                                      productsAsync.valueOrNull!,
                                    )
                                  : null,
                            ),
                          ),
                        ),

                        // 2-Column Product Grid
                        productsAsync.when(
                          data: (products) {
                            if (products.isEmpty) {
                              return SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.all(22),
                                    decoration: BoxDecoration(
                                      color: YerooColors.lightSurfaceTint,
                                      borderRadius: BorderRadius.circular(
                                        YerooRadius.lg,
                                      ),
                                      border: Border.all(
                                        color: YerooColors.lightBorder,
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        const Icon(
                                          Icons.inventory_2_outlined,
                                          size: 38,
                                          color: YerooColors.richBlack,
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          searchQuery.isNotEmpty
                                              ? 'No products match "$searchQuery"'
                                              : 'No products found in $selectedCategory',
                                          textAlign: TextAlign.center,
                                          style: YerooTypography.cardTitle,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Try another product category or clear your search.',
                                          textAlign: TextAlign.center,
                                          style: YerooTypography.cardSubtitle,
                                        ),
                                        if (searchQuery.isNotEmpty ||
                                            selectedCategory != 'All') ...[
                                          const SizedBox(height: 12),
                                          YerooPrimaryButton(
                                            label: 'Reset Filters',
                                            onPressed: () {
                                              _clearSearch();
                                              ref
                                                      .read(
                                                        selectedShopCategoryProvider
                                                            .notifier,
                                                      )
                                                      .state =
                                                  'All';
                                            },
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }

                            return SliverPadding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                              sliver: SliverGrid(
                                delegate: SliverChildBuilderDelegate((_, idx) {
                                  final product = products[idx];
                                  return YerooProductCard(
                                    name: product.name,
                                    description: product.description,
                                    price: product.price,
                                    rating: product.rating,
                                    imageUrl: product.imageUrl,
                                    onCardTap: () =>
                                        _showProductDetailSheet(product),
                                    onAddToCartTap: () =>
                                        _addProductToCart(product),
                                  );
                                }, childCount: products.length),
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      mainAxisSpacing: 12,
                                      crossAxisSpacing: 12,
                                      childAspectRatio: 0.68,
                                    ),
                              ),
                            );
                          },
                          loading: () => SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            sliver: SliverGrid(
                              delegate: SliverChildBuilderDelegate(
                                (_, __) => const YerooSurfaceCard(
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: YerooColors.richBlack,
                                      strokeWidth: 2.5,
                                    ),
                                  ),
                                ),
                                childCount: 4,
                              ),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    mainAxisSpacing: 12,
                                    crossAxisSpacing: 12,
                                    childAspectRatio: 0.68,
                                  ),
                            ),
                          ),
                          error: (err, _) => SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: YerooColors.lightSurfaceTint,
                                  borderRadius: BorderRadius.circular(
                                    YerooRadius.lg,
                                  ),
                                  border: Border.all(
                                    color: YerooColors.lightBorder,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.wifi_off_rounded,
                                      color: YerooColors.richBlack,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'Unable to load shopping products. Pull to retry.',
                                        style: YerooTypography.cardSubtitle,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    YerooPrimaryButton(
                                      label: 'Retry',
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      fontSize: 12,
                                      onPressed: () =>
                                          ref.invalidate(shopProductsProvider),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Profile Dropdown Overlay
            if (_isProfileMenuOpen) ...[
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => setState(() => _isProfileMenuOpen = false),
                  child: const SizedBox.expand(),
                ),
              ),
              Positioned(
                top: topPadding + 56,
                right: 16,
                child: YerooProfileDropdown(
                  fullName: fullName,
                  phone: phone,
                  onProfileInfoTap: () {
                    setState(() => _isProfileMenuOpen = false);
                    ref.read(currentTabProvider.notifier).state = 3;
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                  onLogoutTap: () {
                    setState(() => _isProfileMenuOpen = false);
                    Navigator.of(context).popUntil((route) => route.isFirst);
                    ref.read(authProvider.notifier).logout();
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ShopProductDetailSheet extends StatefulWidget {
  final ShopProductModel product;
  final ValueChanged<int> onAddToCart;

  const _ShopProductDetailSheet({
    required this.product,
    required this.onAddToCart,
  });

  @override
  State<_ShopProductDetailSheet> createState() =>
      _ShopProductDetailSheetState();
}

class _ShopProductDetailSheetState extends State<_ShopProductDetailSheet> {
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final total = p.price * _quantity;
    final priceText = 'ETB ${NumberFormat('#,##0').format(total.round())}';

    return Container(
      decoration: const BoxDecoration(
        color: YerooColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: YerooColors.lightBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(YerooRadius.lg),
              child: Container(
                height: 190,
                width: double.infinity,
                color: YerooColors.lightSurfaceTint,
                child: Image.network(
                  p.imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: YerooColors.richBlack,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.shopping_bag_rounded,
                      color: YerooColors.vividYellow,
                      size: 48,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(p.name, style: YerooTypography.sectionTitle),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: YerooColors.vividYellow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 14,
                        color: YerooColors.richBlack,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        p.rating.toStringAsFixed(1),
                        style: YerooTypography.caption.copyWith(
                          color: YerooColors.richBlack,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Sold by ${p.vendorName} • ${p.vendorNeighborhood} (${p.vendorDeliveryTimeRange})',
              style: YerooTypography.cardSubtitle,
            ),
            if (p.brand.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                'Brand: ${p.brand} • ${p.category}',
                style: YerooTypography.caption,
              ),
            ],
            const SizedBox(height: 10),
            Text(
              p.description,
              style: YerooTypography.cardSubtitle.copyWith(fontSize: 13),
            ),
            const Divider(height: 24, color: YerooColors.lightBorder),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.remove_circle_outline_rounded,
                        size: 28,
                        color: YerooColors.richBlack,
                      ),
                      onPressed: _quantity > 1
                          ? () => setState(() => _quantity--)
                          : null,
                    ),
                    Text('$_quantity', style: YerooTypography.sectionTitle),
                    IconButton(
                      icon: const Icon(
                        Icons.add_circle_outline_rounded,
                        size: 28,
                        color: YerooColors.richBlack,
                      ),
                      onPressed: () => setState(() => _quantity++),
                    ),
                  ],
                ),
                Text(
                  priceText,
                  style: YerooTypography.sectionTitle.copyWith(fontSize: 20),
                ),
              ],
            ),
            const SizedBox(height: 14),
            YerooPrimaryButton(
              label: 'Add to Cart',
              showArrow: true,
              fullWidth: true,
              padding: const EdgeInsets.symmetric(vertical: 14),
              fontSize: 15,
              onPressed: () {
                Navigator.pop(context);
                widget.onAddToCart(_quantity);
              },
            ),
          ],
        ),
      ),
    );
  }
}
