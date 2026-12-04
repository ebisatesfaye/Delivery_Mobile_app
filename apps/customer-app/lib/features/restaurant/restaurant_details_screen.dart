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
import 'restaurant_model.dart';
import 'restaurant_provider.dart';

class RestaurantDetailsScreen extends ConsumerStatefulWidget {
  final String restaurantId;

  const RestaurantDetailsScreen({super.key, required this.restaurantId});

  @override
  ConsumerState<RestaurantDetailsScreen> createState() =>
      _RestaurantDetailsScreenState();
}

class _RestaurantDetailsScreenState
    extends ConsumerState<RestaurantDetailsScreen> {
  static const List<String> _foodTabs = [
    'All Items',
    'Foods',
    'Drinks',
    'Specials',
  ];

  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All Items';
  String _searchQuery = '';
  bool _isProfileMenuOpen = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<MenuItem> _filterItems(List<MenuItem> items) {
    final q = _searchQuery.trim().toLowerCase();
    return items.where((item) {
      if (!item.active) return false;

      if (_selectedCategory == 'Foods') {
        if (item.category.toLowerCase() == 'drinks' ||
            item.category.toLowerCase() == 'drink') {
          return false;
        }
      } else if (_selectedCategory == 'Drinks') {
        final cat = item.category.toLowerCase();
        if (cat != 'drinks' && cat != 'drink' && cat != 'beverages') {
          return false;
        }
      } else if (_selectedCategory == 'Specials') {
        final isSpecialMatch =
            item.isSpecial ||
            item.category.toLowerCase().contains('special') ||
            item.name.toLowerCase().contains('special');
        if (!isSpecialMatch) return false;
      }

      if (q.isNotEmpty) {
        final matchesName = item.name.toLowerCase().contains(q);
        final matchesDesc = item.description.toLowerCase().contains(q);
        final matchesCat = item.category.toLowerCase().contains(q);
        if (!matchesName && !matchesDesc && !matchesCat) return false;
      }

      return true;
    }).toList();
  }

  String _formatReviewCount(int count) {
    if (count >= 1000) {
      final k = count / 1000.0;
      return '${k.toStringAsFixed(1)}k';
    }
    return count.toString();
  }

  void _quickAddOrCustomize(Restaurant restaurant, MenuItem item) {
    if (item.variants.isNotEmpty || item.addons.isNotEmpty) {
      _showItemCustomizationSheet(restaurant, item);
      return;
    }

    final notifier = ref.read(cartProvider.notifier);
    final added = notifier.addToCart(
      restaurant: restaurant,
      menuItem: item,
      addons: const [],
      quantity: 1,
    );

    if (added) {
      _showAddedFeedback(item.name);
    } else {
      _showReplaceBasketDialog(
        restaurant: restaurant,
        item: item,
        addons: const [],
        quantity: 1,
      );
    }
  }

  void _showItemCustomizationSheet(Restaurant restaurant, MenuItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          MenuItemCustomizerSheet(restaurant: restaurant, menuItem: item),
    );
  }

  void _showAddedFeedback(String itemName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: YerooColors.richBlack,
        behavior: SnackBarBehavior.floating,
        content: Text(
          '$itemName added to cart',
          style: const TextStyle(
            color: YerooColors.vividYellow,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  void _showReplaceBasketDialog({
    required Restaurant restaurant,
    required MenuItem item,
    MenuVariant? variant,
    required List<MenuItemAddon> addons,
    required int quantity,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: YerooColors.white,
        title: Text(
          'Start new restaurant basket?',
          style: YerooTypography.sectionTitle,
        ),
        content: Text(
          'Your cart has food items from another restaurant. Clear existing restaurant items and add ${item.name}?',
          style: YerooTypography.cardSubtitle.copyWith(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: TextStyle(color: YerooColors.mutedOnLight),
            ),
          ),
          YerooPrimaryButton(
            label: 'Replace & Add',
            onPressed: () {
              final cart = ref.read(cartProvider.notifier);
              cart.clearCart();
              cart.addToCart(
                restaurant: restaurant,
                menuItem: item,
                variant: variant,
                addons: addons,
                quantity: quantity,
              );
              Navigator.pop(ctx);
              _showAddedFeedback(item.name);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detailsAsync = ref.watch(
      restaurantDetailsProvider(widget.restaurantId),
    );
    final locationAsync = ref.watch(customerLocationProvider);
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
                // A. Dark Header (no cart icon, static location icon)
                YerooAppHeader(
                  showBackButton: true,
                  showLocationDetails: false,
                  areaName: locationAsync.valueOrNull?.areaName ?? 'Nekemte',
                  onLocationTap: () {
                    setState(() => _isProfileMenuOpen = false);
                    showLocationPickerSheet(context, ref);
                  },
                  onProfileTap: () {
                    setState(() => _isProfileMenuOpen = !_isProfileMenuOpen);
                  },
                ),

                // Main Content
                Expanded(
                  child: detailsAsync.when(
                    data: (restaurant) {
                      final location = locationAsync.valueOrNull;
                      final distanceKm = location == null
                          ? null
                          : LocationService.distanceInKm(
                              location.latitude,
                              location.longitude,
                              restaurant.latitude,
                              restaurant.longitude,
                            );
                      final visibleItems = _filterItems(restaurant.menuItems);

                      return RefreshIndicator(
                        color: YerooColors.richBlack,
                        backgroundColor: YerooColors.vividYellow,
                        onRefresh: () async {
                          ref.invalidate(
                            restaurantDetailsProvider(widget.restaurantId),
                          );
                        },
                        child: CustomScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          slivers: [
                            // B. Restaurant Information Banner
                            SliverToBoxAdapter(
                              child: _RestaurantInfoBanner(
                                restaurant: restaurant,
                                distanceKm: distanceKm,
                                reviewsText: _formatReviewCount(
                                  restaurant.reviewCount,
                                ),
                              ),
                            ),

                            // C. Restaurant Food Search
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  16,
                                  14,
                                ),
                                child: YerooSearchField(
                                  controller: _searchController,
                                  hintText: 'Search in this restaurant...',
                                  showTrailingSearchCircle: false,
                                  showBorder: true,
                                  height: 48,
                                  onChanged: (val) =>
                                      setState(() => _searchQuery = val),
                                  onClear: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                ),
                              ),
                            ),

                            // D. Horizontally Scrollable Food Categories
                            SliverToBoxAdapter(
                              child: SizedBox(
                                height: 48,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  itemCount: _foodTabs.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 10),
                                  itemBuilder: (_, idx) {
                                    final tab = _foodTabs[idx];
                                    final selected = tab == _selectedCategory;
                                    return GestureDetector(
                                      onTap: () => setState(
                                        () => _selectedCategory = tab,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 180,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 18,
                                              vertical: 9,
                                            ),
                                            decoration: BoxDecoration(
                                              color: selected
                                                  ? YerooColors.vividYellow
                                                  : YerooColors
                                                        .lightSurfaceTint,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    YerooRadius.pill,
                                                  ),
                                              border: Border.all(
                                                color: selected
                                                    ? YerooColors.vividYellow
                                                    : YerooColors.lightBorder,
                                              ),
                                            ),
                                            child: Text(
                                              tab,
                                              style: YerooTypography.buttonLabel
                                                  .copyWith(
                                                    fontSize: 13.5,
                                                    fontWeight: selected
                                                        ? FontWeight.w800
                                                        : FontWeight.w600,
                                                  ),
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 180,
                                            ),
                                            height: 3,
                                            width: selected ? 34 : 0,
                                            decoration: BoxDecoration(
                                              color: YerooColors.vividYellow,
                                              borderRadius:
                                                  BorderRadius.circular(2),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),

                            const SliverToBoxAdapter(
                              child: SizedBox(height: 8),
                            ),

                            // E. Restaurant Menu List
                            if (visibleItems.isEmpty)
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.all(20),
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
                                          Icons.restaurant_menu_rounded,
                                          size: 38,
                                          color: YerooColors.richBlack,
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          _searchQuery.isNotEmpty
                                              ? 'No menu items match "$_searchQuery"'
                                              : 'No items available in $_selectedCategory',
                                          textAlign: TextAlign.center,
                                          style: YerooTypography.cardTitle,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Try another category or clear your search filter.',
                                          textAlign: TextAlign.center,
                                          style: YerooTypography.cardSubtitle,
                                        ),
                                        if (_searchQuery.isNotEmpty ||
                                            _selectedCategory !=
                                                'All Items') ...[
                                          const SizedBox(height: 12),
                                          YerooPrimaryButton(
                                            label: 'Show All Items',
                                            onPressed: () {
                                              _searchController.clear();
                                              setState(() {
                                                _searchQuery = '';
                                                _selectedCategory = 'All Items';
                                              });
                                            },
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            else
                              SliverPadding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  4,
                                  16,
                                  20,
                                ),
                                sliver: SliverList.separated(
                                  itemCount: visibleItems.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 12),
                                  itemBuilder: (_, idx) {
                                    final item = visibleItems[idx];
                                    return YerooFoodMenuCard(
                                      name: item.name,
                                      description: item.description,
                                      price: item.price,
                                      imageUrl: item.imageUrl,
                                      onCardTap: () =>
                                          _showItemCustomizationSheet(
                                            restaurant,
                                            item,
                                          ),
                                      onAddTap: () => _quickAddOrCustomize(
                                        restaurant,
                                        item,
                                      ),
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                    loading: () => const Center(
                      child: CircularProgressIndicator(
                        color: YerooColors.richBlack,
                      ),
                    ),
                    error: (err, _) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.wifi_off_rounded,
                              size: 44,
                              color: YerooColors.richBlack,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Unable to load restaurant menu',
                              style: YerooTypography.sectionTitle,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '$err',
                              textAlign: TextAlign.center,
                              style: YerooTypography.cardSubtitle,
                            ),
                            const SizedBox(height: 16),
                            YerooPrimaryButton(
                              label: 'Retry',
                              onPressed: () => ref.invalidate(
                                restaurantDetailsProvider(widget.restaurantId),
                              ),
                            ),
                          ],
                        ),
                      ),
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

class _RestaurantInfoBanner extends StatelessWidget {
  final Restaurant restaurant;
  final double? distanceKm;
  final String reviewsText;

  const _RestaurantInfoBanner({
    required this.restaurant,
    required this.distanceKm,
    required this.reviewsText,
  });

  @override
  Widget build(BuildContext context) {
    final distancePart = distanceKm != null
        ? '${distanceKm!.toStringAsFixed(1)} km • '
        : '';

    return ClipPath(
      clipper: _BannerBottomCurveClipper(),
      child: SizedBox(
        height: 158,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              restaurant.coverImage,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  Container(color: YerooColors.richBlack),
            ),
            // Dark overlay for crisp text legibility
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    YerooColors.richBlack.withValues(alpha: 0.62),
                    YerooColors.richBlack.withValues(alpha: 0.88),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Circular white restaurant logo badge
                  Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      color: YerooColors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: YerooColors.white, width: 2),
                      boxShadow: YerooShadows.card,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child:
                        restaurant.logoUrl != null &&
                            restaurant.logoUrl!.isNotEmpty
                        ? Image.network(
                            restaurant.logoUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _DefaultRestaurantEmblem(name: restaurant.name),
                          )
                        : _DefaultRestaurantEmblem(name: restaurant.name),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          restaurant.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: YerooTypography.greetingBase.copyWith(
                            fontSize: 20,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: YerooColors.vividYellow,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${restaurant.rating.toStringAsFixed(1)} ($reviewsText reviews)',
                              style: YerooTypography.greetingSubtitle.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: YerooColors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              color: YerooColors.vividYellow,
                              size: 15,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '$distancePart${restaurant.deliveryTimeRange}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: YerooTypography.greetingSubtitle
                                    .copyWith(
                                      fontSize: 12.5,
                                      color: YerooColors.white,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Bottom-right Open Now / Closed pill
            Positioned(
              right: 16,
              bottom: 18,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: YerooColors.richBlack,
                  borderRadius: BorderRadius.circular(YerooRadius.pill),
                  border: Border.all(
                    color: YerooColors.vividYellow,
                    width: 1.2,
                  ),
                  boxShadow: YerooShadows.card,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: restaurant.active
                            ? YerooColors.vividYellow
                            : YerooColors.white.withValues(alpha: 0.45),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      restaurant.active ? 'Open Now' : 'Closed',
                      style: YerooTypography.caption.copyWith(
                        color: YerooColors.vividYellow,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DefaultRestaurantEmblem extends StatelessWidget {
  final String name;
  const _DefaultRestaurantEmblem({required this.name});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.restaurant_rounded,
            color: YerooColors.richBlack,
            size: 28,
          ),
          const SizedBox(height: 2),
          Text(
            name,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: YerooTypography.caption.copyWith(
              color: YerooColors.richBlack,
              fontSize: 8.5,
              height: 1.05,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerBottomCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path()
      ..lineTo(0, size.height - 16)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height + 10,
        size.width,
        size.height - 16,
      )
      ..lineTo(size.width, 0)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class MenuItemCustomizerSheet extends ConsumerStatefulWidget {
  final Restaurant restaurant;
  final MenuItem menuItem;

  const MenuItemCustomizerSheet({
    super.key,
    required this.restaurant,
    required this.menuItem,
  });

  @override
  ConsumerState<MenuItemCustomizerSheet> createState() =>
      _MenuItemCustomizerSheetState();
}

class _MenuItemCustomizerSheetState
    extends ConsumerState<MenuItemCustomizerSheet> {
  MenuVariant? _selectedVariant;
  final List<MenuItemAddon> _selectedAddons = [];
  int _quantity = 1;

  @override
  void initState() {
    super.initState();
    if (widget.menuItem.variants.isNotEmpty) {
      _selectedVariant = widget.menuItem.variants.first;
    }
  }

  double get _totalPrice {
    double price = widget.menuItem.price;
    if (_selectedVariant != null) {
      price += _selectedVariant!.additionalPrice;
    }
    for (final addon in _selectedAddons) {
      price += addon.price;
    }
    return price * _quantity;
  }

  @override
  Widget build(BuildContext context) {
    final priceLabel =
        'ETB ${NumberFormat('#,##0').format(_totalPrice.round())}';

    return Container(
      decoration: const BoxDecoration(
        color: YerooColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 16,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: YerooColors.lightBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    widget.menuItem.imageUrl,
                    width: 78,
                    height: 78,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 78,
                      height: 78,
                      color: YerooColors.richBlack,
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.restaurant_rounded,
                        color: YerooColors.vividYellow,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.menuItem.name,
                        style: YerooTypography.sectionTitle,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.menuItem.description,
                        style: YerooTypography.cardSubtitle,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 28, color: YerooColors.lightBorder),
            if (widget.menuItem.variants.isNotEmpty) ...[
              Text('Select Portion', style: YerooTypography.cardTitle),
              const SizedBox(height: 8),
              ...widget.menuItem.variants.map((variant) {
                return RadioListTile<MenuVariant>(
                  contentPadding: EdgeInsets.zero,
                  title: Text(variant.name, style: YerooTypography.cardTitle),
                  secondary: Text(
                    '+ETB ${variant.additionalPrice.toInt()}',
                    style: YerooTypography.buttonLabel,
                  ),
                  value: variant,
                  groupValue: _selectedVariant,
                  activeColor: YerooColors.richBlack,
                  onChanged: (val) => setState(() => _selectedVariant = val),
                );
              }),
              const Divider(height: 24, color: YerooColors.lightBorder),
            ],
            if (widget.menuItem.addons.isNotEmpty) ...[
              Text('Addons', style: YerooTypography.cardTitle),
              const SizedBox(height: 8),
              ...widget.menuItem.addons.map((addon) {
                final checked = _selectedAddons.contains(addon);
                return CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(addon.name, style: YerooTypography.cardTitle),
                  secondary: Text(
                    '+ETB ${addon.price.toInt()}',
                    style: YerooTypography.buttonLabel,
                  ),
                  value: checked,
                  activeColor: YerooColors.richBlack,
                  checkColor: YerooColors.vividYellow,
                  onChanged: (val) {
                    setState(() {
                      if (val == true) {
                        _selectedAddons.add(addon);
                      } else {
                        _selectedAddons.remove(addon);
                      }
                    });
                  },
                );
              }),
              const Divider(height: 24, color: YerooColors.lightBorder),
            ],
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
                    Text(
                      _quantity.toString(),
                      style: YerooTypography.sectionTitle,
                    ),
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
                  priceLabel,
                  style: YerooTypography.sectionTitle.copyWith(fontSize: 20),
                ),
              ],
            ),
            const SizedBox(height: 14),
            YerooPrimaryButton(
              label: 'Add to Cart',
              fullWidth: true,
              padding: const EdgeInsets.symmetric(vertical: 14),
              fontSize: 15,
              onPressed: _addToCart,
            ),
          ],
        ),
      ),
    );
  }

  void _addToCart() {
    final cart = ref.read(cartProvider.notifier);
    final added = cart.addToCart(
      restaurant: widget.restaurant,
      menuItem: widget.menuItem,
      variant: _selectedVariant,
      addons: _selectedAddons,
      quantity: _quantity,
    );

    if (added) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${widget.menuItem.name} added to cart',
            style: const TextStyle(
              color: YerooColors.vividYellow,
              fontWeight: FontWeight.w700,
            ),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: YerooColors.richBlack,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: YerooColors.white,
        title: Text('Start new basket?', style: YerooTypography.sectionTitle),
        content: Text(
          'Your cart has items from another restaurant. Clear it and add this item?',
          style: YerooTypography.cardSubtitle,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: TextStyle(color: YerooColors.mutedOnLight),
            ),
          ),
          YerooPrimaryButton(
            label: 'Start New Basket',
            onPressed: () {
              cart.clearCart();
              cart.addToCart(
                restaurant: widget.restaurant,
                menuItem: widget.menuItem,
                variant: _selectedVariant,
                addons: _selectedAddons,
                quantity: _quantity,
              );
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}
