import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../restaurant/restaurant_model.dart';

class CartItem {
  final MenuItem menuItem;
  final MenuVariant? variant;
  final List<MenuItemAddon> addons;
  final int quantity;

  CartItem({
    required this.menuItem,
    this.variant,
    required this.addons,
    required this.quantity,
  });

  double get unitPrice {
    double price = menuItem.price;
    if (variant != null) {
      price += variant!.additionalPrice;
    }
    for (final addon in addons) {
      price += addon.price;
    }
    return price;
  }

  double get totalPrice => unitPrice * quantity;

  CartItem copyWith({
    MenuItem? menuItem,
    MenuVariant? variant,
    List<MenuItemAddon>? addons,
    int? quantity,
  }) {
    return CartItem(
      menuItem: menuItem ?? this.menuItem,
      variant: variant ?? this.variant,
      addons: addons ?? this.addons,
      quantity: quantity ?? this.quantity,
    );
  }
}

class CartState {
  final String? restaurantId;
  final String? restaurantName;
  final double deliveryFee;
  final List<CartItem> items;

  CartState({
    this.restaurantId,
    this.restaurantName,
    this.deliveryFee = 0.0,
    required this.items,
  });

  double get subtotal {
    return items.fold(0.0, (sum, item) => sum + item.totalPrice);
  }

  double get total => subtotal + deliveryFee;

  CartState copyWith({
    String? restaurantId,
    String? restaurantName,
    double? deliveryFee,
    List<CartItem>? items,
  }) {
    return CartState(
      restaurantId: restaurantId ?? this.restaurantId,
      restaurantName: restaurantName ?? this.restaurantName,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      items: items ?? this.items,
    );
  }
}

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier() : super(CartState(items: []));

  bool addToCart({
    required Restaurant restaurant,
    required MenuItem menuItem,
    MenuVariant? variant,
    required List<MenuItemAddon> addons,
    int quantity = 1,
  }) {
    // Check if we are ordering from a different restaurant
    if (state.items.isNotEmpty && state.restaurantId != restaurant.id) {
      return false; // Requires clearing cart first
    }

    final List<CartItem> updatedItems = List.from(state.items);
    
    // Check if identical item already exists (same variants, same addons)
    int existingIndex = -1;
    for (int i = 0; i < updatedItems.length; i++) {
      final item = updatedItems[i];
      if (item.menuItem.id == menuItem.id && 
          item.variant?.id == variant?.id &&
          _areAddonsEqual(item.addons, addons)) {
        existingIndex = i;
        break;
      }
    }

    if (existingIndex != -1) {
      final item = updatedItems[existingIndex];
      updatedItems[existingIndex] = item.copyWith(quantity: item.quantity + quantity);
    } else {
      updatedItems.add(CartItem(
        menuItem: menuItem,
        variant: variant,
        addons: addons,
        quantity: quantity,
      ));
    }

    state = CartState(
      restaurantId: restaurant.id,
      restaurantName: restaurant.name,
      deliveryFee: restaurant.deliveryFee,
      items: updatedItems,
    );
    return true;
  }

  void updateQuantity(int index, int newQuantity) {
    if (newQuantity <= 0) {
      removeFromCart(index);
      return;
    }
    final List<CartItem> updatedItems = List.from(state.items);
    updatedItems[index] = updatedItems[index].copyWith(quantity: newQuantity);
    state = state.copyWith(items: updatedItems);
  }

  void removeFromCart(int index) {
    final List<CartItem> updatedItems = List.from(state.items);
    updatedItems.removeAt(index);

    if (updatedItems.isEmpty) {
      clearCart();
    } else {
      state = state.copyWith(items: updatedItems);
    }
  }

  void clearCart() {
    state = CartState(items: []);
  }

  bool _areAddonsEqual(List<MenuItemAddon> a, List<MenuItemAddon> b) {
    if (a.length != b.length) return false;
    final idsA = a.map((x) => x.id).toSet();
    final idsB = b.map((x) => x.id).toSet();
    return idsA.difference(idsB).isEmpty;
  }
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier();
});
