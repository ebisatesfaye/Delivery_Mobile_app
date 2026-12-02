class ShopVendorModel {
  final String id;
  final String name;
  final String description;
  final String neighborhood;
  final String landmark;
  final double latitude;
  final double longitude;
  final double rating;
  final String deliveryTimeRange;
  final double deliveryFee;

  const ShopVendorModel({
    required this.id,
    required this.name,
    required this.description,
    required this.neighborhood,
    required this.landmark,
    required this.latitude,
    required this.longitude,
    required this.rating,
    required this.deliveryTimeRange,
    required this.deliveryFee,
  });

  factory ShopVendorModel.fromJson(Map<String, dynamic> json) {
    return ShopVendorModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Yeroo Shop Partner',
      description: json['description'] as String? ?? '',
      neighborhood: json['neighborhood'] as String? ?? 'Nekemte',
      landmark: json['landmark'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 9.09,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 36.55,
      rating: (json['rating'] as num?)?.toDouble() ?? 4.7,
      deliveryTimeRange: json['deliveryTimeRange'] as String? ?? '25-40 min',
      deliveryFee: (json['deliveryFee'] as num?)?.toDouble() ?? 50.0,
    );
  }
}

class ShopProductModel {
  final String id;
  final String vendorId;
  final String vendorName;
  final double vendorDeliveryFee;
  final String vendorNeighborhood;
  final String vendorDeliveryTimeRange;
  final double vendorLatitude;
  final double vendorLongitude;
  final String name;
  final String description;
  final String brand;
  final String category;
  final double price;
  final String imageUrl;
  final double rating;
  final int reviewCount;
  final bool inStock;
  final bool isPopular;

  const ShopProductModel({
    required this.id,
    required this.vendorId,
    required this.vendorName,
    required this.vendorDeliveryFee,
    required this.vendorNeighborhood,
    required this.vendorDeliveryTimeRange,
    required this.vendorLatitude,
    required this.vendorLongitude,
    required this.name,
    required this.description,
    required this.brand,
    required this.category,
    required this.price,
    required this.imageUrl,
    required this.rating,
    required this.reviewCount,
    required this.inStock,
    required this.isPopular,
  });

  factory ShopProductModel.fromJson(Map<String, dynamic> json) {
    final vendor = json['vendor'] as Map<String, dynamic>? ?? {};
    return ShopProductModel(
      id: json['id'] as String,
      vendorId: json['vendorId'] as String? ?? (vendor['id'] as String? ?? ''),
      vendorName: vendor['name'] as String? ?? 'Yeroo Shop Partner',
      vendorDeliveryFee: (vendor['deliveryFee'] as num?)?.toDouble() ?? 50.0,
      vendorNeighborhood: vendor['neighborhood'] as String? ?? 'Nekemte',
      vendorDeliveryTimeRange:
          vendor['deliveryTimeRange'] as String? ?? '25-40 min',
      vendorLatitude: (vendor['latitude'] as num?)?.toDouble() ?? 9.09,
      vendorLongitude: (vendor['longitude'] as num?)?.toDouble() ?? 36.55,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      brand: json['brand'] as String? ?? '',
      category: json['category'] as String? ?? 'More',
      price: (json['price'] as num).toDouble(),
      imageUrl: json['imageUrl'] as String? ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 4.6,
      reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 50,
      inStock: json['inStock'] as bool? ?? true,
      isPopular: json['isPopular'] as bool? ?? true,
    );
  }
}
