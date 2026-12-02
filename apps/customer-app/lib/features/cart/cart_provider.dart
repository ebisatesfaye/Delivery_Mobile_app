import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../restaurant/restaurant_model.dart';
import '../shop/shop_model.dart';

enum CartSourceType { restaurant, shop }

class CartItem {
  final CartSourceType sourceType;
  final String sourceId;
  final String sourceName;
  final double sourceDeliveryFee;
  final MenuItem? menuItem;
  final ShopProductModel? shopProduct;
  final MenuVariant? variant;
  final List<MenuItemAddon> addons;
  final int quantity;

  CartItem({
    this.sourceType = CartSourceType.restaurant,
    String? sourceId,
    String? sourceName,
    this.sourceDeliveryFee = 50.0,
    this.menuItem,
    this.shopProduct,
    this.variant,
    this.addons = const [],
    required this.quantity,
  })  : assert(menuItem != null || shopProduct != null,
            'CartItem requires either menuItem or shopProduct'),
        sourceId = sourceId ??
            (menuItem?.restaurantId ?? shopProduct?.vendorId ?? ''),
        sourceName = sourceName ??
            (shopProduct?.vendorName ?? 'Yeroo Partner');

  String get itemId => menuItem?.id ?? shopProduct!.id;
  String get displayName => menuItem?.name ?? shopProduct!.name;
  String get imageUrl => menuItem?.imageUrl ?? shopProduct!.imageUrl;
  String get groupKey => '${sourceType.name}:$sourceId';

  double get unitPrice {
    if (shopProduct != null) {
      return shopProduct!.price;
    }
    double price = menuItem!.price;
    if (variant != null) {
      price += variant!.additionalPrice;
    }
    for (final addon in addons) {
      price += addon.price;
    }
    return price;
  }

  double get totalPrice => unitPrice * quantity;

  Map<String, dynamic> toOrderItemPayload() {
    if (shopProduct != null) {
      return {
        'productId': shopProduct!.id,
        'vendorId': shopProduct!.vendorId,
        'quantity': quantity,
      };
    }
    return {
      'menuItemId': menuItem!.id,
      'restaurantId': menuItem!.restaurantId,
      'quantity': quantity,
      if (variant != null) 'variantId': variant!.id,
      'addonIds': addons.map((a) => a.id).toList(),
    };
  }

  CartItem copyWith({
    int? quantity,
  }) {
    return CartItem(
      sourceType: sourceType,
      sourceId: sourceId,
      sourceName: sourceName,
      sourceDeliveryFee: sourceDeliveryFee,
      menuItem: menuItem,
      shopProduct: shopProduct,
      variant: variant,
      addons: addons,
      quantity: quantity ?? this.quantity,
    );
  }
}

class CartState {
  final String? restaurantId;
  final String? restaurantName;
  final List<CartItem> items;

  CartState({
    this.restaurantId,
    this.restaurantName,
    required this.items,
  });

  int get totalItemCount =>
      items.fold<int>(0, (sum, item) => sum + item.quantity);

  double get subtotal =>
      items.fold(0.0, (sum, item) => sum + item.totalPrice);

  /// Sums one delivery fee per distinct restaurant or shop vendor in the cart.
  double get deliveryFee {
    final fees = <String, double>{};
    for (final item in items) {
      fees[item.groupKey] = item.sourceDeliveryFee;
    }
    return fees.values.fold(0.0, (sum, fee) => sum + fee);
  }

  double get total => subtotal + deliveryFee;

  Map<String, List<CartItem>> get groupedBySource {
    final map = <String, List<CartItem>>{};
    for (final item in items) {
      map.putIfAbsent(item.groupKey, () => []).add(item);
    }
    return map;
  }

  CartState copyWith({
    String? restaurantId,
    String? restaurantName,
    List<CartItem>? items,
  }) {
    return CartState(
      restaurantId: restaurantId ?? this.restaurantId,
      restaurantName: restaurantName ?? this.restaurantName,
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
    // Preserve single-restaurant safeguard when mixing two different restaurants.
    final hasOtherRestaurant = state.items.any((i) =>
        i.sourceType == CartSourceType.restaurant &&
        i.sourceId != restaurant.id);
    if (hasOtherRestaurant) {
      return false;
    }

    final updatedItems = List<CartItem>.from(state.items);
    int existingIndex = -1;
    for (int i = 0; i < updatedItems.length; i++) {
      final item = updatedItems[i];
      if (item.sourceType == CartSourceType.restaurant &&
          item.menuItem?.id == menuItem.id &&
          item.variant?.id == variant?.id &&
          _areAddonsEqual(item.addons, addons)) {
        existingIndex = i;
        break;
      }
    }

    if (existingIndex != -1) {
      final item = updatedItems[existingIndex];
      updatedItems[existingIndex] =
          item.copyWith(quantity: item.quantity + quantity);
    } else {
      updatedItems.add(CartItem(
        sourceType: CartSourceType.restaurant,
        sourceId: restaurant.id,
        sourceName: restaurant.name,
        sourceDeliveryFee: restaurant.deliveryFee,
        menuItem: menuItem,
        variant: variant,
        addons: List<MenuItemAddon>.from(addons),
        quantity: quantity,
      ));
    }

    state = CartState(
      restaurantId: restaurant.id,
      restaurantName: restaurant.name,
      items: updatedItems,
    );
    return true;
  }

  void addProductToCart(
    ShopProductModel product, {
    int quantity = 1,
  }) {
    final updatedItems = List<CartItem>.from(state.items);
    final existingIndex = updatedItems.indexWhere(
      (i) => i.sourceType == CartSourceType.shop && i.shopProduct?.id == product.id,
    );

    if (existingIndex != -1) {
      final item = updatedItems[existingIndex];
      updatedItems[existingIndex] =
          item.copyWith(quantity: item.quantity + quantity);
    } else {
      updatedItems.add(CartItem(
        sourceType: CartSourceType.shop,
        sourceId: product.vendorId,
        sourceName: product.vendorName,
        sourceDeliveryFee: product.vendorDeliveryFee,
        shopProduct: product,
        quantity: quantity,
      ));
    }

    state = CartState(
      restaurantId: state.restaurantId,
      restaurantName: state.restaurantName,
      items: updatedItems,
    );
  }

  void updateQuantity(int index, int newQuantity) {
    if (index < 0 || index >= state.items.length) return;
    if (newQuantity <= 0) {
      removeFromCart(index);
      return;
    }
    final updatedItems = List<CartItem>.from(state.items);
    updatedItems[index] = updatedItems[index].copyWith(quantity: newQuantity);
    state = state.copyWith(items: updatedItems);
  }

  void removeFromCart(int index) {
    if (index < 0 || index >= state.items.length) return;
    final updatedItems = List<CartItem>.from(state.items);
    updatedItems.removeAt(index);

    if (updatedItems.isEmpty) {
      clearCart();
    } else {
      final firstRestaurant = updatedItems.cast<CartItem?>().firstWhere(
            (i) => i?.sourceType == CartSourceType.restaurant,
            orElse: () => null,
          );
      state = CartState(
        restaurantId: firstRestaurant?.sourceId,
        restaurantName: firstRestaurant?.sourceName,
        items: updatedItems,
      );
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
