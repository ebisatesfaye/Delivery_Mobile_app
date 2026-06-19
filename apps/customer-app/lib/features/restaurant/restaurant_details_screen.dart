// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme.dart';
import '../cart/cart_provider.dart';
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
  String _selectedCategory = 'All';

  void _showItemCustomizationSheet(Restaurant restaurant, MenuItem item) {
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
  Widget build(BuildContext context) {
    final detailsAsync = ref.watch(
      restaurantDetailsProvider(widget.restaurantId),
    );

    return Scaffold(
      body: detailsAsync.when(
        data: (restaurant) {
          final categories = [
            'All',
            ...restaurant.menuItems.map((item) => item.category).toSet(),
          ];
          final visibleItems = _selectedCategory == 'All'
              ? restaurant.menuItems
              : restaurant.menuItems
                    .where((item) => item.category == _selectedCategory)
                    .toList();

          return SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 178,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        restaurant.coverImage,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            Container(color: Colors.grey[300]),
                      ),
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.black54, Colors.transparent],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        left: 10,
                        child: IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: SimboTheme.textDark,
                          ),
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              restaurant.name,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: SimboTheme.textDark,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.star,
                            color: SimboTheme.primaryGold,
                            size: 18,
                          ),
                          Text(
                            restaurant.rating.toString(),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        restaurant.description,
                        style: const TextStyle(
                          color: SimboTheme.textMuted,
                          fontSize: 13,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(
                            Icons.place_outlined,
                            color: SimboTheme.textMuted,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '${restaurant.neighborhood} - ${restaurant.landmark}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: SimboTheme.textMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule,
                            color: SimboTheme.textMuted,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            restaurant.deliveryTimeRange,
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(width: 16),
                          const Icon(
                            Icons.delivery_dining,
                            color: SimboTheme.textMuted,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${restaurant.deliveryFee.toInt()} ETB delivery',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 40,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: categories.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final category = categories[index];
                            final selected = category == _selectedCategory;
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
                                setState(() => _selectedCategory = category);
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: visibleItems.isEmpty
                      ? const Center(
                          child: Text(
                            'No products in this category.',
                            style: TextStyle(color: SimboTheme.textMuted),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: visibleItems.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = visibleItems[index];
                            return _ProductRowCard(
                              item: item,
                              onTap: () =>
                                  _showItemCustomizationSheet(restaurant, item),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: SimboTheme.primaryGold),
        ),
        error: (err, _) => Scaffold(
          appBar: AppBar(),
          body: Center(child: Text('Error loading restaurant menu: $err')),
        ),
      ),
    );
  }
}

class _ProductRowCard extends StatelessWidget {
  final MenuItem item;
  final VoidCallback onTap;

  const _ProductRowCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 104,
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
                item.imageUrl,
                width: 88,
                height: 88,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  width: 88,
                  height: 88,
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
                    item.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.description,
                    style: const TextStyle(
                      color: SimboTheme.textMuted,
                      fontSize: 12,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${item.price.toInt()} ETB',
                    style: const TextStyle(
                      color: SimboTheme.accentGreen,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              style: IconButton.styleFrom(
                backgroundColor: SimboTheme.primaryGold,
                foregroundColor: SimboTheme.secondaryCharcoal,
              ),
              tooltip: 'Add',
              icon: const Icon(Icons.add),
              onPressed: onTap,
            ),
          ],
        ),
      ),
    );
  }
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
    return Container(
      decoration: const BoxDecoration(
        color: SimboTheme.backgroundLight,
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
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    widget.menuItem.imageUrl,
                    width: 76,
                    height: 76,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 76,
                      height: 76,
                      color: Colors.grey[200],
                      child: const Icon(Icons.restaurant, color: Colors.grey),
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
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.menuItem.description,
                        style: const TextStyle(
                          color: SimboTheme.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 28),
            if (widget.menuItem.variants.isNotEmpty) ...[
              const Text(
                'Select Portion',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              ...widget.menuItem.variants.map((variant) {
                return RadioListTile<MenuVariant>(
                  contentPadding: EdgeInsets.zero,
                  title: Text(variant.name),
                  secondary: Text('+${variant.additionalPrice.toInt()} ETB'),
                  value: variant,
                  groupValue: _selectedVariant,
                  activeColor: SimboTheme.primaryGold,
                  onChanged: (val) => setState(() => _selectedVariant = val),
                );
              }),
              const Divider(height: 28),
            ],
            if (widget.menuItem.addons.isNotEmpty) ...[
              const Text(
                'Addons',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              ...widget.menuItem.addons.map((addon) {
                final checked = _selectedAddons.contains(addon);
                return CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(addon.name),
                  secondary: Text('+${addon.price.toInt()} ETB'),
                  value: checked,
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
              }),
              const Divider(height: 28),
            ],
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
                    Text(
                      _quantity.toString(),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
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
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: SimboTheme.accentGreen,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _addToCart,
              child: const Text('Add to Basket'),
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
          content: Text('${widget.menuItem.name} added to basket'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: SimboTheme.accentGreen,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Start new basket?'),
        content: const Text(
          'Your basket has items from another restaurant. Clear it and add this product?',
        ),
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
                  content: Text('${widget.menuItem.name} added to basket'),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: SimboTheme.accentGreen,
                ),
              );
            },
            child: const Text(
              'Start New Basket',
              style: TextStyle(color: SimboTheme.errorRed),
            ),
          ),
        ],
      ),
    );
  }
}
