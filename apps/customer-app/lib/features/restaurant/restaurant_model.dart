class Restaurant {
  final String id;
  final String name;
  final String description;
  final String neighborhood;
  final String landmark;
  final double latitude;
  final double longitude;
  final String coverImage;
  final bool active;
  final double rating;
  final String deliveryTimeRange;
  final double deliveryFee;
  final List<MenuItem> menuItems;

  Restaurant({
    required this.id,
    required this.name,
    required this.description,
    required this.neighborhood,
    required this.landmark,
    required this.latitude,
    required this.longitude,
    required this.coverImage,
    required this.active,
    required this.rating,
    required this.deliveryTimeRange,
    required this.deliveryFee,
    required this.menuItems,
  });

  factory Restaurant.fromJson(Map<String, dynamic> json) {
    return Restaurant(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      neighborhood: json['neighborhood'] as String,
      landmark: json['landmark'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      coverImage: json['coverImage'] as String,
      active: json['active'] as bool,
      rating: (json['rating'] as num).toDouble(),
      deliveryTimeRange: json['deliveryTimeRange'] as String,
      deliveryFee: (json['deliveryFee'] as num).toDouble(),
      menuItems: json['menuItems'] != null
          ? (json['menuItems'] as List)
              .map((item) => MenuItem.fromJson(item as Map<String, dynamic>))
              .toList()
          : [],
    );
  }
}

class MenuItem {
  final String id;
  final String restaurantId;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final String category;
  final bool active;
  final List<MenuVariant> variants;
  final List<MenuItemAddon> addons;

  MenuItem({
    required this.id,
    required this.restaurantId,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
    required this.active,
    required this.variants,
    required this.addons,
  });

  factory MenuItem.fromJson(Map<String, dynamic> json) {
    return MenuItem(
      id: json['id'] as String,
      restaurantId: json['restaurantId'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      price: (json['price'] as num).toDouble(),
      imageUrl: json['imageUrl'] as String,
      category: json['category'] as String,
      active: json['active'] as bool,
      variants: json['variants'] != null
          ? (json['variants'] as List)
              .map((v) => MenuVariant.fromJson(v as Map<String, dynamic>))
              .toList()
          : [],
      addons: json['addons'] != null
          ? (json['addons'] as List)
              .map((a) => MenuItemAddon.fromJson(a as Map<String, dynamic>))
              .toList()
          : [],
    );
  }
}

class MenuVariant {
  final String id;
  final String menuItemId;
  final String name;
  final double additionalPrice;

  MenuVariant({
    required this.id,
    required this.menuItemId,
    required this.name,
    required this.additionalPrice,
  });

  factory MenuVariant.fromJson(Map<String, dynamic> json) {
    return MenuVariant(
      id: json['id'] as String,
      menuItemId: json['menuItemId'] as String,
      name: json['name'] as String,
      additionalPrice: (json['additionalPrice'] as num).toDouble(),
    );
  }
}

class MenuItemAddon {
  final String id;
  final String menuItemId;
  final String name;
  final double price;

  MenuItemAddon({
    required this.id,
    required this.menuItemId,
    required this.name,
    required this.price,
  });

  factory MenuItemAddon.fromJson(Map<String, dynamic> json) {
    return MenuItemAddon(
      id: json['id'] as String,
      menuItemId: json['menuItemId'] as String,
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
    );
  }
}
