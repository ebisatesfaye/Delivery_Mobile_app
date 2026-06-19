import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/location_service.dart';
import '../../core/theme.dart';
import '../auth/auth_provider.dart';
import '../cart/cart_provider.dart';
import '../checkout/checkout_screen.dart';
import '../orders/order_history_screen.dart';
import '../restaurant/restaurant_details_screen.dart';
import '../restaurant/restaurant_model.dart';
import '../restaurant/restaurant_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final List<String> _categories = [
    'All',
    'Traditional',
    'Burgers',
    'Drinks',
    'Pizzas',
  ];
  String _activeCategory = 'All';

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final restaurantsAsync = ref.watch(restaurantsProvider);
    final locationAsync = ref.watch(customerLocationProvider);
    final cart = ref.watch(cartProvider);
    final userName = authState.user?['name'] ?? 'Customer';

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Selam, $userName',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: SimboTheme.textMuted,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Row(
              children: [
                const Icon(
                  Icons.my_location,
                  color: SimboTheme.primaryGold,
                  size: 18,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    locationAsync.when(
                      data: (location) => location.isFallback
                          ? 'Nekemte center'
                          : 'Current location',
                      loading: () => 'Getting your location...',
                      error: (_, _) => 'Nekemte center',
                    ),
                    style: Theme.of(
                      context,
                    ).textTheme.titleLarge?.copyWith(fontSize: 16),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Orders',
            icon: const Icon(
              Icons.history,
              color: SimboTheme.secondaryCharcoal,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OrderHistoryScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout, color: SimboTheme.errorRed),
            onPressed: () => ref.read(authProvider.notifier).logout(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Search products, hotels, or restaurants',
                  prefixIcon: Icon(Icons.search, color: SimboTheme.textMuted),
                ),
                onChanged: (val) =>
                    ref.read(searchQueryProvider.notifier).state = val,
              ),
              const SizedBox(height: 14),
              _LocationSummary(locationAsync: locationAsync),
              const SizedBox(height: 16),
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final category = _categories[index];
                    final selected = _activeCategory == category;
                    return ChoiceChip(
                      selected: selected,
                      showCheckmark: false,
                      label: Text(category),
                      selectedColor: SimboTheme.secondaryCharcoal,
                      backgroundColor: SimboTheme.surfaceWhite,
                      labelStyle: TextStyle(
                        color: selected
                            ? SimboTheme.surfaceWhite
                            : SimboTheme.textDark,
                        fontWeight: FontWeight.w700,
                      ),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      onSelected: (_) {
                        setState(() => _activeCategory = category);
                        ref.read(searchQueryProvider.notifier).state =
                            category == 'All' ? '' : category;
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Near you in Nekemte',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: SimboTheme.textDark,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      ref.invalidate(customerLocationProvider);
                      ref.invalidate(restaurantsProvider);
                    },
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Refresh'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: restaurantsAsync.when(
                  data: (restaurants) {
                    if (restaurants.isEmpty) {
                      return const Center(
                        child: Text(
                          'No nearby hotels or restaurants found.',
                          style: TextStyle(color: SimboTheme.textMuted),
                        ),
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: () async {
                        ref.invalidate(customerLocationProvider);
                        ref.invalidate(restaurantsProvider);
                      },
                      child: ListView.separated(
                        padding: EdgeInsets.only(
                          top: 4,
                          bottom: cart.items.isNotEmpty ? 96 : 24,
                        ),
                        itemCount: restaurants.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final restaurant = restaurants[index];
                          final location = locationAsync.valueOrNull;
                          final distanceKm = location == null
                              ? null
                              : LocationService.distanceInKm(
                                  location.latitude,
                                  location.longitude,
                                  restaurant.latitude,
                                  restaurant.longitude,
                                );
                          return _RestaurantRowCard(
                            restaurant: restaurant,
                            distanceKm: distanceKm,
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
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      color: SimboTheme.primaryGold,
                    ),
                  ),
                  error: (err, _) =>
                      Center(child: Text('Error loading restaurants: $err')),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomSheet: cart.items.isNotEmpty
          ? Container(
              color: SimboTheme.backgroundLight,
              padding: const EdgeInsets.all(16.0),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: SimboTheme.primaryGold,
                  foregroundColor: SimboTheme.secondaryCharcoal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () =>
                    ref.read(cartStatusProvider).openCheckout(context),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.shopping_bag_outlined),
                        const SizedBox(width: 8),
                        Text(
                          '${cart.items.fold<int>(0, (sum, i) => sum + i.quantity)} items',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    Flexible(
                      child: Text(
                        'Checkout - ${cart.total.toInt()} ETB',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}

class _LocationSummary extends StatelessWidget {
  final AsyncValue<CustomerLocation> locationAsync;

  const _LocationSummary({required this.locationAsync});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SimboTheme.secondaryCharcoal,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.delivery_dining,
            color: SimboTheme.primaryGold,
            size: 30,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: locationAsync.when(
              data: (location) => Text(
                location.isFallback
                    ? 'Using Nekemte center to find nearby restaurants and couriers.'
                    : 'Finding nearby restaurants and available couriers from your location.',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              loading: () => const Text(
                'Getting your location before showing nearby restaurants.',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              error: (_, _) => const Text(
                'Location unavailable. Showing restaurants around Nekemte center.',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RestaurantRowCard extends StatelessWidget {
  final Restaurant restaurant;
  final double? distanceKm;
  final VoidCallback onTap;

  const _RestaurantRowCard({
    required this.restaurant,
    required this.distanceKm,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 112,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: SimboTheme.surfaceWhite,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                restaurant.coverImage,
                width: 96,
                height: 96,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  width: 96,
                  height: 96,
                  color: Colors.grey[200],
                  child: const Icon(Icons.restaurant, color: Colors.grey),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    restaurant.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    restaurant.description,
                    style: const TextStyle(
                      color: SimboTheme.textMuted,
                      fontSize: 12,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.star,
                        color: SimboTheme.primaryGold,
                        size: 15,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        restaurant.rating.toString(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Icon(
                        Icons.schedule,
                        color: SimboTheme.textMuted,
                        size: 15,
                      ),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          restaurant.deliveryTimeRange,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  distanceKm == null
                      ? '-- km'
                      : '${distanceKm!.toStringAsFixed(1)} km',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: SimboTheme.accentGreen,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: SimboTheme.primaryGold.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${restaurant.deliveryFee.toInt()} ETB',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

final cartStatusProvider = Provider((ref) => CartStatusHelper());

class CartStatusHelper {
  void openCheckout(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CheckoutScreen()),
    );
  }
}
