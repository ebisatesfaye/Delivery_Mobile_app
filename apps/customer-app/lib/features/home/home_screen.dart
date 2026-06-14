import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/auth_provider.dart';
import '../restaurant/restaurant_provider.dart';
import '../restaurant/restaurant_details_screen.dart';
import '../cart/cart_provider.dart';
import '../orders/order_history_screen.dart';
import '../checkout/checkout_screen.dart';
import '../../core/theme.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final List<String> _neighborhoods = ['All', 'Bole', 'Kazanchis', 'Piassa', 'Saris', 'Megenagna', 'CMC'];
  final List<Map<String, String>> _categories = [
    {'name': 'All', 'icon': '🍴'},
    {'name': 'Traditional', 'icon': '🍛'},
    {'name': 'Burgers', 'icon': '🍔'},
    {'name': 'Drinks', 'icon': '☕'},
  ];
  String _activeCategory = 'All';

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final selectedNeighborhood = ref.watch(selectedNeighborhoodProvider);
    final restaurantsAsync = ref.watch(restaurantsProvider);
    final cart = ref.watch(cartProvider);

    final userName = authState.user?['name'] ?? 'Guest';

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 80,
        backgroundColor: SimboTheme.surfaceWhite,
        title: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selam, $userName 👋',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: SimboTheme.textMuted,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  children: [
                    const Icon(Icons.location_on, color: SimboTheme.primaryGold, size: 18),
                    const SizedBox(width: 4),
                    DropdownButton<String>(
                      value: selectedNeighborhood,
                      underline: const SizedBox(),
                      icon: const Icon(Icons.keyboard_arrow_down, color: SimboTheme.textDark, size: 18),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 16),
                      items: _neighborhoods.map((n) {
                        return DropdownMenuItem(value: n, child: Text(n));
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          ref.read(selectedNeighborhoodProvider.notifier).state = val;
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: SimboTheme.secondaryCharcoal),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OrderHistoryScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: SimboTheme.errorRed),
            onPressed: () {
              ref.read(authProvider.notifier).logout();
            },
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(restaurantsProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search Bar
              TextField(
                decoration: InputDecoration(
                  hintText: 'Search restaurants or dishes...',
                  prefixIcon: const Icon(Icons.search, color: SimboTheme.textMuted),
                  fillColor: Colors.grey[100],
                ),
                onChanged: (val) {
                  ref.read(searchQueryProvider.notifier).state = val;
                },
              ),
              const SizedBox(height: 24),

              // Addis Banners
              Container(
                height: 150,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [SimboTheme.secondaryCharcoal, Color(0xFF423833)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -20,
                      bottom: -20,
                      child: Icon(
                        Icons.coffee_maker,
                        size: 160,
                        color: SimboTheme.primaryGold.withOpacity(0.08),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: SimboTheme.primaryGold,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'COFFEE SPECIALS',
                              style: TextStyle(
                                color: SimboTheme.secondaryCharcoal,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Tomoca Coffee Ceremony',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Text(
                            'Fresh roast macchiato delivered to your gate.',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Categories Quick Filter
              const Text(
                'Explore Food Categories',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: SimboTheme.textDark),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 48,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final cat = _categories[index];
                    final isSelected = _activeCategory == cat['name'];
                    return FilterChip(
                      selected: isSelected,
                      showCheckmark: false,
                      label: Row(
                        children: [
                          Text(cat['icon']!),
                          const SizedBox(width: 6),
                          Text(cat['name']!),
                        ],
                      ),
                      labelStyle: TextStyle(
                        color: isSelected ? SimboTheme.surfaceWhite : SimboTheme.textDark,
                        fontWeight: FontWeight.bold,
                      ),
                      selectedColor: SimboTheme.secondaryCharcoal,
                      backgroundColor: Colors.grey[100],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide.none,
                      ),
                      onSelected: (selected) {
                        setState(() {
                          _activeCategory = cat['name']!;
                        });
                        ref.read(searchQueryProvider.notifier).state = 
                            cat['name'] == 'All' ? '' : cat['name']!;
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),

              // Restaurant Header
              const Text(
                'Popular in Addis Ababa',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: SimboTheme.textDark),
              ),
              const SizedBox(height: 12),

              // Restaurants List Loader
              restaurantsAsync.when(
                data: (restaurants) {
                  if (restaurants.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 40.0),
                        child: Text(
                          'No restaurants found in this area.',
                          style: TextStyle(color: SimboTheme.textMuted),
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: restaurants.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final rest = restaurants[index];
                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => RestaurantDetailsScreen(restaurantId: rest.id),
                            ),
                          );
                        },
                        child: Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                                child: Image.network(
                                  rest.coverImage,
                                  height: 160,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    height: 160,
                                    color: Colors.grey[200],
                                    child: const Icon(Icons.image, size: 40, color: Colors.grey),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            rest.name,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Row(
                                          children: [
                                            const Icon(Icons.star, color: SimboTheme.primaryGold, size: 18),
                                            const SizedBox(width: 2),
                                            Text(
                                              rest.rating.toString(),
                                              style: const TextStyle(fontWeight: FontWeight.bold),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      rest.description,
                                      style: const TextStyle(color: SimboTheme.textMuted, fontSize: 13),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Icon(Icons.schedule, color: Colors.grey[600], size: 16),
                                        const SizedBox(width: 4),
                                        Text(
                                          rest.deliveryTimeRange,
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                        ),
                                        const SizedBox(width: 16),
                                        Icon(Icons.delivery_dining, color: Colors.grey[600], size: 16),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${rest.deliveryFee.toInt()} ETB',
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                        ),
                                        const SizedBox(width: 16),
                                        Icon(Icons.place_outlined, color: Colors.grey[600], size: 16),
                                        const SizedBox(width: 4),
                                        Text(
                                          rest.neighborhood,
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    )
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 40.0),
                    child: CircularProgressIndicator(color: SimboTheme.primaryGold),
                  ),
                ),
                error: (err, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40.0),
                    child: Text('Error loading restaurants: $err'),
                  ),
                ),
              ),
              
              // Spacing at bottom for persistent cart bar
              if (cart.items.isNotEmpty) const SizedBox(height: 80),
            ],
          ),
        ),
      ),
      // Persistent Cart Indicator at bottom
      bottomSheet: cart.items.isNotEmpty
          ? Container(
              color: Colors.transparent,
              padding: const EdgeInsets.all(16.0),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: SimboTheme.primaryGold,
                  foregroundColor: SimboTheme.secondaryCharcoal,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () {
                  // Navigate to Checkout directly, or show cart drawer
                  ref.read(cartStatusProvider).openCheckout(context);
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.shopping_bag_outlined),
                        const SizedBox(width: 8),
                        Text(
                          '${cart.items.fold<int>(0, (sum, i) => sum + i.quantity)} Items in Cart',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    Text(
                      'Checkout (${cart.total.toInt()} ETB)',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}

// Quick state helper for checkout routing
final cartStatusProvider = Provider((ref) => CartStatusHelper());

class CartStatusHelper {
  void openCheckout(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CheckoutScreen()),
    );
  }
}
