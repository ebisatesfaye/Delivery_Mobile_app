import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'restaurant_provider.dart';
import 'restaurant_model.dart';
import '../cart/cart_provider.dart';
import '../../core/theme.dart';

class RestaurantDetailsScreen extends ConsumerWidget {
  final String restaurantId;
  const RestaurantDetailsScreen({super.key, required this.restaurantId});

  void _showItemCustomizationSheet(BuildContext context, WidgetRef ref, Restaurant restaurant, MenuItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return MenuItemCustomizerSheet(restaurant: restaurant, menuItem: item);
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailsAsync = ref.watch(restaurantDetailsProvider(restaurantId));

    return Scaffold(
      body: detailsAsync.when(
        data: (restaurant) {
          // Group menu items by category
          final Map<String, List<MenuItem>> categories = {};
          for (final item in restaurant.menuItems) {
            categories.putIfAbsent(item.category, () => []).add(item);
          }

          return CustomScrollView(
            slivers: [
              // Cover Image Header
              SliverAppBar(
                expandedHeight: 200.0,
                floating: false,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        restaurant.coverImage,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(color: Colors.grey[300]),
                      ),
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.black54, Colors.transparent],
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Restaurant Info
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              restaurant.name,
                              style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 24),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: SimboTheme.primaryGold.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.star, color: SimboTheme.primaryGold, size: 18),
                                const SizedBox(width: 2),
                                Text(
                                  restaurant.rating.toString(),
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: SimboTheme.secondaryCharcoal),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        restaurant.description,
                        style: const TextStyle(color: SimboTheme.textMuted, fontSize: 14),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Icon(Icons.place_outlined, color: SimboTheme.textMuted, size: 16),
                          const SizedBox(width: 4),
                          Text('${restaurant.neighborhood} (${restaurant.landmark})', style: const TextStyle(fontSize: 12, color: SimboTheme.textMuted)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(Icons.schedule, color: SimboTheme.textMuted, size: 16),
                          const SizedBox(width: 4),
                          Text(restaurant.deliveryTimeRange, style: const TextStyle(fontSize: 12, color: SimboTheme.textMuted)),
                          const SizedBox(width: 16),
                          const Icon(Icons.delivery_dining, color: SimboTheme.textMuted, size: 16),
                          const SizedBox(width: 4),
                          Text('${restaurant.deliveryFee.toInt()} ETB delivery', style: const TextStyle(fontSize: 12, color: SimboTheme.textMuted)),
                        ],
                      ),
                      const Divider(height: 40),
                    ],
                  ),
                ),
              ),

              // Categories & Items
              ...categories.entries.map((entry) {
                final categoryName = entry.key;
                final items = entry.value;

                return SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                        child: Text(
                          categoryName,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: SimboTheme.secondaryCharcoal),
                        ),
                      ),
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 16),
                        itemBuilder: (context, idx) {
                          final item = items[idx];
                          return InkWell(
                            onTap: () => _showItemCustomizationSheet(context, ref, restaurant, item),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: SimboTheme.surfaceWhite,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: const Color(0xFFF1F5F9)),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.name,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          item.description,
                                          style: const TextStyle(color: SimboTheme.textMuted, fontSize: 12),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          '${item.price.toInt()} ETB',
                                          style: const TextStyle(fontWeight: FontWeight.bold, color: SimboTheme.accentGreen),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      item.imageUrl,
                                      width: 80,
                                      height: 80,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        width: 80,
                                        height: 80,
                                        color: Colors.grey[200],
                                        child: const Icon(Icons.restaurant, color: Colors.grey),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                );
              }),
              
              // End spacing
              const SliverToBoxAdapter(child: SizedBox(height: 40)),
            ],
          );
        },
        loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator(color: SimboTheme.primaryGold)),
        ),
        error: (err, _) => Scaffold(
          appBar: AppBar(),
          body: Center(child: Text('Error loading restaurant menu: $err')),
        ),
      ),
    );
  }
}

// Bottom sheet customizer
class MenuItemCustomizerSheet extends ConsumerStatefulWidget {
  final Restaurant restaurant;
  final MenuItem menuItem;

  const MenuItemCustomizerSheet({
    super.key,
    required this.restaurant,
    required this.menuItem,
  });

  @override
  ConsumerState<MenuItemCustomizerSheet> createState() => _MenuItemCustomizerSheetState();
}

class _MenuItemCustomizerSheetState extends ConsumerState<MenuItemCustomizerSheet> {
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
    return Container(
      decoration: const BoxDecoration(
        color: SimboTheme.backgroundLight,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Slide Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Item basic details
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.menuItem.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.menuItem.description,
                        style: const TextStyle(color: SimboTheme.textMuted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    widget.menuItem.imageUrl,
                    width: 70,
                    height: 70,
                    fit: BoxFit.cover,
                  ),
                ),
              ],
            ),
            const Divider(height: 30),

            // Variants (if any)
            if (widget.menuItem.variants.isNotEmpty) ...[
              const Text(
                'Select Size/Portion',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 10),
              Column(
                children: widget.menuItem.variants.map((v) {
                  return RadioListTile<MenuVariant>(
                    title: Text(v.name),
                    secondary: Text('+${v.additionalPrice.toInt()} ETB'),
                    value: v,
                    groupValue: _selectedVariant,
                    activeColor: SimboTheme.primaryGold,
                    onChanged: (val) {
                      setState(() {
                        _selectedVariant = val;
                      });
                    },
                  );
                }).toList(),
              ),
              const Divider(height: 30),
            ],

            // Addons (if any)
            if (widget.menuItem.addons.isNotEmpty) ...[
              const Text(
                'Customize / Addons',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 10),
              Column(
                children: widget.menuItem.addons.map((addon) {
                  final isChecked = _selectedAddons.contains(addon);
                  return CheckboxListTile(
                    title: Text(addon.name),
                    secondary: Text('+${addon.price.toInt()} ETB'),
                    value: isChecked,
                    activeColor: SimboTheme.primaryGold,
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
                }).toList(),
              ),
              const Divider(height: 30),
            ],

            // Quantity selector and Add button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline, size: 28),
                      onPressed: _quantity > 1
                          ? () => setState(() => _quantity--)
                          : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12.0),
                      child: Text(
                        _quantity.toString(),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline, size: 28),
                      onPressed: () => setState(() => _quantity++),
                    ),
                  ],
                ),
                Text(
                  '${_totalPrice.toInt()} ETB',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: SimboTheme.accentGreen),
                ),
              ],
            ),
            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: () {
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
                      content: Text('${widget.menuItem.name} added to cart!'),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: SimboTheme.accentGreen,
                    ),
                  );
                } else {
                  // Prompt to clear cart
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Start New Basket?'),
                      content: const Text('Your basket contains items from another restaurant. Would you like to clear it and start fresh?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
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
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('${widget.menuItem.name} added to cart!'),
                                behavior: SnackBarBehavior.floating,
                                backgroundColor: SimboTheme.accentGreen,
                              ),
                            );
                          },
                          child: const Text('Start New Basket', style: TextStyle(color: SimboTheme.errorRed)),
                        ),
                      ],
                    ),
                  );
                }
              },
              child: const Text('Add to Basket'),
            ),
          ],
        ),
      ),
    );
  }
}
