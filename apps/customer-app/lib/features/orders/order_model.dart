class OrderModel {
  final String id;
  final String customerId;
  final String restaurantId;
  final String status;
  final double total;
  final double deliveryFee;
  final String paymentMethod;
  final String paymentStatus;
  final String neighborhood;
  final String landmark;
  final double latitude;
  final double longitude;
  final DateTime createdAt;
  final String restaurantName;
  final String? restaurantCoverImage;
  final List<OrderItemModel> items;

  OrderModel({
    required this.id,
    required this.customerId,
    required this.restaurantId,
    required this.status,
    required this.total,
    required this.deliveryFee,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.neighborhood,
    required this.landmark,
    required this.latitude,
    required this.longitude,
    required this.createdAt,
    required this.restaurantName,
    this.restaurantCoverImage,
    required this.items,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: json['id'] as String,
      customerId: json['customerId'] as String,
      restaurantId: (json['restaurantId'] ?? json['vendorId'] ?? '') as String,
      status: json['status'] as String,
      total: (json['total'] as num).toDouble(),
      deliveryFee: (json['deliveryFee'] as num).toDouble(),
      paymentMethod: json['paymentMethod'] as String,
      paymentStatus: json['paymentStatus'] as String,
      neighborhood: json['neighborhood'] as String,
      landmark: json['landmark'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      restaurantName: json['restaurantName'] as String? ?? 'Restaurant',
      restaurantCoverImage: json['restaurantCoverImage'] as String?,
      items: json['items'] != null
          ? (json['items'] as List)
              .map((item) => OrderItemModel.fromJson(item as Map<String, dynamic>))
              .toList()
          : [],
    );
  }
}

class OrderItemModel {
  final String id;
  final String menuItemId;
  final String name;
  final int quantity;
  final double price;
  final String? variantName;
  final List<OrderAddonModel> addons;

  OrderItemModel({
    required this.id,
    required this.menuItemId,
    required this.name,
    required this.quantity,
    required this.price,
    this.variantName,
    required this.addons,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      id: json['id'] as String,
      menuItemId: (json['menuItemId'] ?? json['productId'] ?? '') as String,
      name: json['name'] as String,
      quantity: json['quantity'] as int,
      price: (json['price'] as num).toDouble(),
      variantName: json['variantName'] as String?,
      addons: json['addons'] != null
          ? (json['addons'] as List)
              .map((addon) => OrderAddonModel.fromJson(addon as Map<String, dynamic>))
              .toList()
          : [],
    );
  }
}

class OrderAddonModel {
  final String id;
  final String name;
  final double price;

  OrderAddonModel({
    required this.id,
    required this.name,
    required this.price,
  });

  factory OrderAddonModel.fromJson(Map<String, dynamic> json) {
    return OrderAddonModel(
      id: json['id'] as String,
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
    );
  }
}
