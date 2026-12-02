import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/location_service.dart';
import '../../core/widgets/yeroo_components.dart';
import '../../core/yeroo_design_system.dart';
import '../auth/auth_provider.dart';
import '../restaurant/restaurant_details_screen.dart';
import '../restaurant/restaurant_model.dart';
import '../restaurant/restaurant_provider.dart';
import '../shop/shopping_screen.dart';
import 'home_models.dart';
import 'home_providers.dart';
import 'home_widgets.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  Timer? _searchDebounce;

  bool _isProfileMenuOpen = false;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {}); // refresh clear icon visibility
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 260), () {
      if (!mounted) return;
      final trimmed = value.trim();
      ref.read(homeSearchQueryProvider.notifier).state = trimmed;
      ref.read(searchQueryProvider.notifier).state = trimmed;
    });
  }

  void _submitSearch() {
    _searchDebounce?.cancel();
    final trimmed = _searchController.text.trim();
    ref.read(homeSearchQueryProvider.notifier).state = trimmed;
    ref.read(searchQueryProvider.notifier).state = trimmed;
    _searchFocusNode.unfocus();
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    ref.read(homeSearchQueryProvider.notifier).state = '';
    ref.read(searchQueryProvider.notifier).state = '';
    setState(() {});
  }

  String _firstName(Map<String, dynamic>? user) {
    final full = (user?['name'] as String? ?? '').trim();
    if (full.isEmpty) return 'Guest';
    return full.split(RegExp(r'\s+')).first;
  }

  String _trackingStatusText(AsyncValue<CustomerLocation> locationAsync) {
    return locationAsync.when(
      data: (loc) {
        switch (loc.trackingStatus) {
          case LocationTrackingStatus.gpsActive:
            return 'Tracking your location...';
          case LocationTrackingStatus.manualSelection:
            return 'Manual area • Tap to change';
          case LocationTrackingStatus.serviceDisabled:
            return 'Location off • Tap to select';
          case LocationTrackingStatus.permissionDenied:
            return 'Select location manually';
        }
      },
      loading: () => 'Tracking your location...',
      error: (_, __) => 'Select location manually',
    );
  }

  void _handleBannerAction(YerooBannerItem banner) {
    if (banner.targetType == 'RESTAURANT' &&
        banner.targetId != null &&
        banner.targetId!.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              RestaurantDetailsScreen(restaurantId: banner.targetId!),
        ),
      );
      return;
    }

    if (banner.targetType == 'CATEGORY') {
      final cat = ServiceCategory.fromApi(banner.targetId);
      if (cat == ServiceCategory.shopping) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ShoppingScreen()),
        );
        return;
      }
      ref.read(selectedCategoryProvider.notifier).state = cat;
      return;
    }

    _searchFocusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final locationAsync = ref.watch(customerLocationProvider);
    final bannersAsync = ref.watch(bannersProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final searchQuery = ref.watch(homeSearchQueryProvider);
    final restaurantsAsync = ref.watch(restaurantsProvider);

    final user = authState.user;
    final fullName = (user?['name'] as String? ?? 'Yeroo Customer').trim();
    final phone = (user?['phone'] as String? ?? '').trim();
    final firstName = _firstName(user);
    final topPadding = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: YerooColors.white,
        body: Stack(
          children: [
            // Keep top status-bar area Rich Black on overscroll.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: topPadding + 140,
              child: const ColoredBox(color: YerooColors.richBlack),
            ),

            RefreshIndicator(
              color: YerooColors.richBlack,
              backgroundColor: YerooColors.vividYellow,
              onRefresh: () async {
                ref.invalidate(customerLocationProvider);
                ref.invalidate(bannersProvider);
                ref.invalidate(restaurantsProvider);
                ref.invalidate(deliveryServicesProvider);
                if (searchQuery.isNotEmpty) {
                  ref.invalidate(unifiedSearchProvider);
                }
              },
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // Top Header + Greeting + Search straddling the curved backdrop
                  SliverToBoxAdapter(
                    child: CustomPaint(
                      painter: YerooHeaderBackdropPainter(),
                      child: SafeArea(
                        bottom: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // A. Header Row
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                              child: Row(
                                children: [
                                  const YerooBrandBadge(logoSize: 32),
                                  Container(
                                    width: 1,
                                    height: 30,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    color: YerooColors.white
                                        .withValues(alpha: 0.22),
                                  ),
                                  Expanded(
                                    child: InkWell(
                                      onTap: () {
                                        setState(
                                            () => _isProfileMenuOpen = false);
                                        showLocationPickerSheet(
                                          context,
                                          ref,
                                          locationAsync.valueOrNull,
                                        );
                                      },
                                      borderRadius:
                                          BorderRadius.circular(YerooRadius.md),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 4,
                                        ),
                                        child: Row(
                                          children: [
                                            Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.location_on_rounded,
                                                  color:
                                                      YerooColors.vividYellow,
                                                  size: 20,
                                                ),
                                                Icon(
                                                  Icons.near_me_rounded,
                                                  color:
                                                      YerooColors.vividYellow,
                                                  size: 9,
                                                ),
                                              ],
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Flexible(
                                                        child: Text(
                                                          locationAsync.when(
                                                            data: (loc) =>
                                                                loc.areaName,
                                                            loading: () =>
                                                                'Nekemte',
                                                            error: (_, __) =>
                                                                'Nekemte',
                                                          ),
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: YerooTypography
                                                              .brandPrimary
                                                              .copyWith(
                                                            fontSize: 15,
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 3),
                                                      const Icon(
                                                        Icons
                                                            .keyboard_arrow_down_rounded,
                                                        color:
                                                            YerooColors.white,
                                                        size: 18,
                                                      ),
                                                    ],
                                                  ),
                                                  Text(
                                                    _trackingStatusText(
                                                        locationAsync),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: YerooTypography
                                                        .caption
                                                        .copyWith(
                                                      color: YerooColors
                                                          .mutedOnDark,
                                                      fontSize: 11,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // Profile avatar button
                                  GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _isProfileMenuOpen =
                                            !_isProfileMenuOpen;
                                      });
                                    },
                                    child: Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: YerooColors.richBlack,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: YerooColors.vividYellow,
                                          width: 1.8,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.person_outline_rounded,
                                        color: YerooColors.white,
                                        size: 22,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // B. User Greeting
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 18, 16, 18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  RichText(
                                    text: TextSpan(
                                      children: [
                                        TextSpan(
                                          text: 'Hello, ',
                                          style: YerooTypography.greetingBase,
                                        ),
                                        TextSpan(
                                          text: '$firstName!',
                                          style:
                                              YerooTypography.greetingHighlight,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Order anything, anytime in Nekemte',
                                    style: YerooTypography.greetingSubtitle,
                                  ),
                                ],
                              ),
                            ),

                            // D. Search Bar
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
                              child: YerooSearchField(
                                controller: _searchController,
                                focusNode: _searchFocusNode,
                                onChanged: _onSearchChanged,
                                onSearchTap: _submitSearch,
                                onClear: _clearSearch,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // E. Promotional Banner Carousel (hidden while viewing search results)
                  if (searchQuery.isEmpty)
                    SliverToBoxAdapter(
                      child: bannersAsync.when(
                        data: (banners) {
                          if (banners.isEmpty) return const SizedBox.shrink();
                          return YerooPromoCarousel(
                            banners:
                                banners.map((b) => b.toBannerItem()).toList(),
                            onBannerTap: _handleBannerAction,
                          );
                        },
                        loading: () => Container(
                          height: 170,
                          margin: const EdgeInsets.symmetric(horizontal: 18),
                          decoration: BoxDecoration(
                            color: YerooColors.richBlack,
                            borderRadius: BorderRadius.circular(YerooRadius.xl),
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

                  // F. Quick Service Categories
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 20),
                      child: SizedBox(
                        height: 82,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: ServiceCategory.values.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 10),
                          itemBuilder: (_, idx) {
                            final category = ServiceCategory.values[idx];
                            final isSelected = selectedCategory == category;
                            return YerooCategoryCard(
                              label: category.label,
                              selected: isSelected,
                              icon: _buildCategoryIcon(category, isSelected),
                              onTap: () {
                                if (category == ServiceCategory.shopping) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const ShoppingScreen(),
                                    ),
                                  );
                                  return;
                                }
                                ref
                                    .read(selectedCategoryProvider.notifier)
                                    .state = category;
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ),

                  // Unified Search Results OR Category-driven Discovery
                  if (searchQuery.isNotEmpty)
                    SliverToBoxAdapter(
                      child: _buildSearchResultsSection(
                        searchQuery,
                        locationAsync.valueOrNull,
                      ),
                    )
                  else if (selectedCategory == ServiceCategory.food)
                    SliverToBoxAdapter(
                      child: _buildNearestRestaurantsSection(
                        restaurantsAsync,
                        locationAsync.valueOrNull,
                      ),
                    )
                  else
                    SliverToBoxAdapter(
                      child: _buildServicesSection(
                        selectedCategory,
                        locationAsync.valueOrNull,
                      ),
                    ),

                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              ),
            ),

            // C. Profile Dropdown Overlay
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
                  },
                  onLogoutTap: () {
                    setState(() => _isProfileMenuOpen = false);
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

  Widget _buildCategoryIcon(ServiceCategory category, bool selected) {
    switch (category) {
      case ServiceCategory.food:
        return const Icon(
          Icons.restaurant_rounded,
          color: YerooColors.richBlack,
          size: 26,
        );
      case ServiceCategory.shopping:
        return const Icon(
          Icons.shopping_cart_rounded,
          color: YerooColors.richBlack,
          size: 26,
        );
      case ServiceCategory.package:
        return YerooPackageIcon(
          size: 26,
          fillColor: YerooColors.richBlack,
          seamColor: selected ? YerooColors.vividYellow : YerooColors.white,
        );
      case ServiceCategory.laundry:
        return const Icon(
          Icons.checkroom_rounded,
          color: YerooColors.richBlack,
          size: 26,
        );
      case ServiceCategory.others:
        return const Icon(
          Icons.more_horiz_rounded,
          color: YerooColors.richBlack,
          size: 26,
        );
    }
  }

  Widget _buildNearestRestaurantsSection(
    AsyncValue<List<Restaurant>> restaurantsAsync,
    CustomerLocation? location,
  ) {
    final loadedList = restaurantsAsync.valueOrNull ?? const <Restaurant>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: YerooSectionHeader(
            title: 'Nearest Restaurants',
            actionLabel: 'See All',
            onActionTap: loadedList.isEmpty
                ? null
                : () => showAllRestaurantsSheet(context, loadedList, location),
          ),
        ),
        const SizedBox(height: 14),
        restaurantsAsync.when(
          data: (restaurants) {
            if (restaurants.isEmpty) {
              return _buildEmptyState(
                icon: Icons.storefront_outlined,
                title: 'No restaurants available right now',
                subtitle: 'Check back soon or pull down to refresh.',
              );
            }

            return SizedBox(
              height: 224,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                itemCount: restaurants.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, idx) {
                  final restaurant = restaurants[idx];
                  final dist = location == null
                      ? null
                      : LocationService.distanceInKm(
                          location.latitude,
                          location.longitude,
                          restaurant.latitude,
                          restaurant.longitude,
                        );
                  return YerooRestaurantCard(
                    restaurant: restaurant,
                    distanceKm: dist,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RestaurantDetailsScreen(
                            restaurantId: restaurant.id,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            );
          },
          loading: () => SizedBox(
            height: 224,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: 3,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, __) => SizedBox(
                width: 174,
                child: YerooSurfaceCard(
                  child: Center(
                    child: CircularProgressIndicator(
                      color: YerooColors.richBlack,
                      strokeWidth: 2.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
          error: (err, _) => _buildErrorState(
            message: 'Unable to load nearest restaurants.',
            onRetry: () => ref.invalidate(restaurantsProvider),
          ),
        ),
      ],
    );
  }

  Widget _buildServicesSection(
    ServiceCategory category,
    CustomerLocation? location,
  ) {
    final servicesAsync = ref.watch(deliveryServicesProvider(category));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: YerooSectionHeader(
            title: '${category.label} Services',
            actionLabel: 'Custom Request',
            onActionTap: () => showServiceRequestSheet(
              context,
              ref,
              category: category,
            ),
          ),
        ),
        const SizedBox(height: 14),
        servicesAsync.when(
          data: (services) {
            if (services.isEmpty) {
              return _buildEmptyState(
                icon: Icons.local_shipping_outlined,
                title: 'No ${category.label.toLowerCase()} partners listed yet',
                subtitle: 'Submit a custom ${category.label.toLowerCase()} request anytime.',
                actionLabel: 'Request ${category.label}',
                onActionTap: () => showServiceRequestSheet(
                  context,
                  ref,
                  category: category,
                ),
              );
            }

            return SizedBox(
              height: 224,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                itemCount: services.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, idx) {
                  final svc = services[idx];
                  final dist = location == null
                      ? null
                      : LocationService.distanceInKm(
                          location.latitude,
                          location.longitude,
                          svc.latitude,
                          svc.longitude,
                        );
                  return YerooServiceCard(
                    service: svc,
                    distanceKm: dist,
                    onRequestTap: () => showServiceRequestSheet(
                      context,
                      ref,
                      category: category,
                      preselectedService: svc,
                    ),
                  );
                },
              ),
            );
          },
          loading: () => const SizedBox(
            height: 200,
            child: Center(
              child: CircularProgressIndicator(color: YerooColors.richBlack),
            ),
          ),
          error: (_, __) => _buildErrorState(
            message: 'Unable to load ${category.label.toLowerCase()} services.',
            onRetry: () => ref.invalidate(deliveryServicesProvider(category)),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchResultsSection(
    String query,
    CustomerLocation? location,
  ) {
    final searchAsync = ref.watch(unifiedSearchProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          YerooSectionHeader(
            title: 'Search Results for "$query"',
            actionLabel: 'Clear',
            onActionTap: _clearSearch,
          ),
          const SizedBox(height: 12),
          searchAsync.when(
            data: (result) {
              final filteredServices = selectedCategory == ServiceCategory.food
                  ? result.services
                  : result.services
                      .where((s) => s.category == selectedCategory)
                      .toList();

              final noMatches = (selectedCategory == ServiceCategory.food
                      ? result.isEmpty
                      : filteredServices.isEmpty);

              if (noMatches) {
                return _buildEmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No matches for "$query"',
                  subtitle:
                      'Try searching a dish, restaurant, shopping item, laundry, or package.',
                  actionLabel: 'Clear Search',
                  onActionTap: _clearSearch,
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (selectedCategory == ServiceCategory.food &&
                      result.menuItems.isNotEmpty) ...[
                    Text(
                      'Dishes & Items (${result.menuItems.length})',
                      style: YerooTypography.cardTitle,
                    ),
                    const SizedBox(height: 8),
                    ...result.menuItems.map((item) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: YerooSurfaceCard(
                            padding: const EdgeInsets.all(10),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => RestaurantDetailsScreen(
                                    restaurantId: item.restaurantId,
                                  ),
                                ),
                              );
                            },
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius:
                                      BorderRadius.circular(YerooRadius.md),
                                  child: Image.network(
                                    item.imageUrl,
                                    width: 60,
                                    height: 60,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      width: 60,
                                      height: 60,
                                      color: YerooColors.richBlack,
                                      child: const Icon(
                                        Icons.restaurant_menu_rounded,
                                        color: YerooColors.vividYellow,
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
                                        item.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: YerooTypography.cardTitle,
                                      ),
                                      Text(
                                        '${item.restaurantName} • ${item.category}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: YerooTypography.cardSubtitle,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${item.price.toInt()} ETB',
                                        style: YerooTypography.buttonLabel
                                            .copyWith(fontSize: 12.5),
                                      ),
                                    ],
                                  ),
                                ),
                                YerooPrimaryButton(
                                  label: 'Order',
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  fontSize: 12,
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => RestaurantDetailsScreen(
                                          restaurantId: item.restaurantId,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        )),
                    const SizedBox(height: 10),
                  ],
                  if (selectedCategory == ServiceCategory.food &&
                      result.restaurants.isNotEmpty) ...[
                    Text(
                      'Restaurants (${result.restaurants.length})',
                      style: YerooTypography.cardTitle,
                    ),
                    const SizedBox(height: 8),
                    ...result.restaurants.map((r) {
                      final dist = location == null
                          ? null
                          : LocationService.distanceInKm(
                              location.latitude,
                              location.longitude,
                              r.latitude,
                              r.longitude,
                            );
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: YerooSurfaceCard(
                          padding: const EdgeInsets.all(10),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RestaurantDetailsScreen(
                                  restaurantId: r.id,
                                ),
                              ),
                            );
                          },
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius:
                                    BorderRadius.circular(YerooRadius.md),
                                child: Image.network(
                                  r.coverImage,
                                  width: 60,
                                  height: 60,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    width: 60,
                                    height: 60,
                                    color: YerooColors.richBlack,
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
                                      r.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: YerooTypography.cardTitle,
                                    ),
                                    Text(
                                      '${r.neighborhood} • ${dist != null ? '${dist.toStringAsFixed(1)} km' : r.deliveryTimeRange}',
                                      style: YerooTypography.cardSubtitle,
                                    ),
                                  ],
                                ),
                              ),
                              YerooPrimaryButton(
                                label: 'Order',
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                fontSize: 12,
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => RestaurantDetailsScreen(
                                        restaurantId: r.id,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 10),
                  ],
                  if (selectedCategory == ServiceCategory.food &&
                      result.shopProducts.isNotEmpty) ...[
                    Text(
                      'Shopping Products (${result.shopProducts.length})',
                      style: YerooTypography.cardTitle,
                    ),
                    const SizedBox(height: 8),
                    ...result.shopProducts.map((product) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: YerooSurfaceCard(
                            padding: const EdgeInsets.all(10),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ShoppingScreen(),
                                ),
                              );
                            },
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius:
                                      BorderRadius.circular(YerooRadius.md),
                                  child: Image.network(
                                    product.imageUrl,
                                    width: 60,
                                    height: 60,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      width: 60,
                                      height: 60,
                                      color: YerooColors.richBlack,
                                      child: const Icon(
                                        Icons.shopping_bag_rounded,
                                        color: YerooColors.vividYellow,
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
                                        product.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: YerooTypography.cardTitle,
                                      ),
                                      Text(
                                        '${product.vendorName} • ${product.category}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: YerooTypography.cardSubtitle,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'ETB ${product.price.toInt()}',
                                        style: YerooTypography.buttonLabel
                                            .copyWith(fontSize: 12.5),
                                      ),
                                    ],
                                  ),
                                ),
                                YerooPrimaryButton(
                                  label: 'Shop',
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  fontSize: 12,
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const ShoppingScreen(),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        )),
                    const SizedBox(height: 10),
                  ],
                  if (filteredServices.isNotEmpty) ...[
                    Text(
                      'Delivery Services (${filteredServices.length})',
                      style: YerooTypography.cardTitle,
                    ),
                    const SizedBox(height: 8),
                    ...filteredServices.map((svc) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: YerooSurfaceCard(
                            padding: const EdgeInsets.all(10),
                            onTap: () => showServiceRequestSheet(
                              context,
                              ref,
                              category: svc.category,
                              preselectedService: svc,
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius:
                                      BorderRadius.circular(YerooRadius.md),
                                  child: Image.network(
                                    svc.coverImage,
                                    width: 60,
                                    height: 60,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      width: 60,
                                      height: 60,
                                      color: YerooColors.richBlack,
                                      child: const Icon(
                                        Icons.local_shipping_rounded,
                                        color: YerooColors.vividYellow,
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
                                        svc.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: YerooTypography.cardTitle,
                                      ),
                                      Text(
                                        '${svc.category.label} • ${svc.estimatedTime}',
                                        style: YerooTypography.cardSubtitle,
                                      ),
                                    ],
                                  ),
                                ),
                                YerooPrimaryButton(
                                  label: 'Request',
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  fontSize: 12,
                                  onPressed: () => showServiceRequestSheet(
                                    context,
                                    ref,
                                    category: svc.category,
                                    preselectedService: svc,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )),
                  ],
                ],
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: CircularProgressIndicator(color: YerooColors.richBlack),
              ),
            ),
            error: (_, __) => _buildErrorState(
              message: 'Search request failed. Check your connection.',
              onRetry: () => ref.invalidate(unifiedSearchProvider),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    String? actionLabel,
    VoidCallback? onActionTap,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: YerooColors.lightSurfaceTint,
        borderRadius: BorderRadius.circular(YerooRadius.lg),
        border: Border.all(color: YerooColors.lightBorder),
      ),
      child: Column(
        children: [
          Icon(icon, size: 36, color: YerooColors.richBlack),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: YerooTypography.cardTitle,
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: YerooTypography.cardSubtitle,
          ),
          if (actionLabel != null && onActionTap != null) ...[
            const SizedBox(height: 12),
            YerooPrimaryButton(
              label: actionLabel,
              onPressed: onActionTap,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorState({
    required String message,
    required VoidCallback onRetry,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: YerooColors.lightSurfaceTint,
        borderRadius: BorderRadius.circular(YerooRadius.lg),
        border: Border.all(color: YerooColors.lightBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, color: YerooColors.richBlack),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message, style: YerooTypography.cardSubtitle),
          ),
          const SizedBox(width: 8),
          YerooPrimaryButton(
            label: 'Retry',
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            fontSize: 12,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
