import '../../core/widgets/yeroo_components.dart';
import '../restaurant/restaurant_model.dart';
import '../shop/shop_model.dart';

enum ServiceCategory {
  food('FOOD', 'Food'),
  shopping('SHOPPING', 'Shopping'),
  package('PACKAGE', 'Package'),
  laundry('LAUNDRY', 'Laundry'),
  others('OTHERS', 'Others');

  final String apiValue;
  final String label;

  const ServiceCategory(this.apiValue, this.label);

  static ServiceCategory fromApi(String? value) {
    final normalized = (value ?? '').toUpperCase();
    for (final cat in ServiceCategory.values) {
      if (cat.apiValue == normalized) return cat;
    }
    return ServiceCategory.food;
  }
}

class PromotionalBannerModel {
  final String id;
  final String title;
  final String highlightTitle;
  final String subtitle;
  final String ctaText;
  final String imageUrl;
  final String targetType;
  final String? targetId;

  const PromotionalBannerModel({
    required this.id,
    required this.title,
    required this.highlightTitle,
    required this.subtitle,
    required this.ctaText,
    required this.imageUrl,
    required this.targetType,
    this.targetId,
  });

  factory PromotionalBannerModel.fromJson(Map<String, dynamic> json) {
    return PromotionalBannerModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      highlightTitle: json['highlightTitle'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      ctaText: json['ctaText'] as String? ?? 'Order Now',
      imageUrl: json['imageUrl'] as String? ?? '',
      targetType: json['targetType'] as String? ?? 'CATEGORY',
      targetId: json['targetId'] as String?,
    );
  }

  YerooBannerItem toBannerItem() => YerooBannerItem(
        id: id,
        title: title,
        highlightTitle: highlightTitle,
        subtitle: subtitle,
        ctaText: ctaText,
        imageUrl: imageUrl,
        targetType: targetType,
        targetId: targetId,
      );
}

class DeliveryServiceModel {
  final String id;
  final ServiceCategory category;
  final String name;
  final String description;
  final String providerName;
  final String neighborhood;
  final String landmark;
  final double latitude;
  final double longitude;
  final String coverImage;
  final double rating;
  final String estimatedTime;
  final double baseFee;

  const DeliveryServiceModel({
    required this.id,
    required this.category,
    required this.name,
    required this.description,
    required this.providerName,
    required this.neighborhood,
    required this.landmark,
    required this.latitude,
    required this.longitude,
    required this.coverImage,
    required this.rating,
    required this.estimatedTime,
    required this.baseFee,
  });

  factory DeliveryServiceModel.fromJson(Map<String, dynamic> json) {
    return DeliveryServiceModel(
      id: json['id'] as String,
      category: ServiceCategory.fromApi(json['category'] as String?),
      name: json['name'] as String,
      description: json['description'] as String,
      providerName: json['providerName'] as String? ?? 'Yeroo Partner',
      neighborhood: json['neighborhood'] as String? ?? 'Nekemte',
      landmark: json['landmark'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 9.09,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 36.55,
      coverImage: json['coverImage'] as String? ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 4.7,
      estimatedTime: json['estimatedTime'] as String? ?? '20-35 min',
      baseFee: (json['baseFee'] as num?)?.toDouble() ?? 50.0,
    );
  }
}

class MatchedMenuItem {
  final String id;
  final String restaurantId;
  final String restaurantName;
  final String restaurantNeighborhood;
  final String restaurantDeliveryTimeRange;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final String category;

  const MatchedMenuItem({
    required this.id,
    required this.restaurantId,
    required this.restaurantName,
    required this.restaurantNeighborhood,
    required this.restaurantDeliveryTimeRange,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
  });

  factory MatchedMenuItem.fromJson(Map<String, dynamic> json) {
    final rest = json['restaurant'] as Map<String, dynamic>? ?? {};
    return MatchedMenuItem(
      id: json['id'] as String,
      restaurantId: json['restaurantId'] as String? ?? (rest['id'] as String? ?? ''),
      restaurantName: rest['name'] as String? ?? 'Restaurant',
      restaurantNeighborhood: rest['neighborhood'] as String? ?? 'Nekemte',
      restaurantDeliveryTimeRange:
          rest['deliveryTimeRange'] as String? ?? '25-35 min',
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      imageUrl: json['imageUrl'] as String? ?? '',
      category: json['category'] as String? ?? '',
    );
  }
}

class UnifiedSearchResult {
  final List<Restaurant> restaurants;
  final List<MatchedMenuItem> menuItems;
  final List<DeliveryServiceModel> services;
  final List<ShopProductModel> shopProducts;

  const UnifiedSearchResult({
    this.restaurants = const [],
    this.menuItems = const [],
    this.services = const [],
    this.shopProducts = const [],
  });

  bool get isEmpty =>
      restaurants.isEmpty &&
      menuItems.isEmpty &&
      services.isEmpty &&
      shopProducts.isEmpty;

  factory UnifiedSearchResult.fromJson(Map<String, dynamic> json) {
    return UnifiedSearchResult(
      restaurants: (json['restaurants'] as List? ?? [])
          .map((e) => Restaurant.fromJson(e as Map<String, dynamic>))
          .toList(),
      menuItems: (json['menuItems'] as List? ?? [])
          .map((e) => MatchedMenuItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      services: (json['services'] as List? ?? [])
          .map((e) => DeliveryServiceModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      shopProducts: (json['shopProducts'] as List? ?? [])
          .map((e) => ShopProductModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
