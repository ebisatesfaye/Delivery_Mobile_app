import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api_client.dart';
import '../../core/location_service.dart';
import 'home_models.dart';

final currentTabProvider = StateProvider<int>((ref) => 0);

final selectedCategoryProvider =
    StateProvider<ServiceCategory>((ref) => ServiceCategory.food);

final homeSearchQueryProvider = StateProvider<String>((ref) => '');

const List<PromotionalBannerModel> _fallbackBanners = [
  PromotionalBannerModel(
    id: 'fallback-1',
    title: 'Delicious Food',
    highlightTitle: 'Delivered Fast!',
    subtitle: 'Enjoy your favorite meals with Yeroo Delivery',
    ctaText: 'Order Now',
    imageUrl:
        'https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&q=80&w=800',
    targetType: 'CATEGORY',
    targetId: 'FOOD',
  ),
  PromotionalBannerModel(
    id: 'fallback-2',
    title: 'Shop Local,',
    highlightTitle: 'Delivered Today!',
    subtitle: 'Groceries, pharmacy & essentials across Nekemte',
    ctaText: 'Shop Now',
    imageUrl:
        'https://images.unsplash.com/photo-1542838132-92c53300491e?auto=format&fit=crop&q=80&w=800',
    targetType: 'CATEGORY',
    targetId: 'SHOPPING',
  ),
  PromotionalBannerModel(
    id: 'fallback-3',
    title: 'Send Packages',
    highlightTitle: 'In Minutes!',
    subtitle: 'Safe door-to-door courier anywhere in Nekemte',
    ctaText: 'Send Now',
    imageUrl:
        'https://images.unsplash.com/photo-1566576912321-d58ddd7a6088?auto=format&fit=crop&q=80&w=800',
    targetType: 'CATEGORY',
    targetId: 'PACKAGE',
  ),
];

final bannersProvider = FutureProvider<List<PromotionalBannerModel>>((ref) async {
  try {
    final response = await ApiClient().get('/api/banners', authenticated: false);
    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body) as List;
      final banners = data
          .map((item) =>
              PromotionalBannerModel.fromJson(item as Map<String, dynamic>))
          .toList();
      if (banners.isNotEmpty) return banners;
    }
  } catch (_) {}
  return _fallbackBanners;
});

final deliveryServicesProvider =
    FutureProvider.family<List<DeliveryServiceModel>, ServiceCategory>(
  (ref, category) async {
    final location = await ref.watch(customerLocationProvider.future);
    final query = ref.watch(homeSearchQueryProvider).trim();

    final params = <String, String>{
      'category': category.apiValue,
      'lat': location.latitude.toString(),
      'lng': location.longitude.toString(),
      if (query.isNotEmpty) 'search': query,
    };

    final uri = Uri(path: '/api/services', queryParameters: params);
    final response = await ApiClient().get(uri.toString(), authenticated: false);

    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body) as List;
      final services = data
          .map((item) =>
              DeliveryServiceModel.fromJson(item as Map<String, dynamic>))
          .toList();
      services.sort((a, b) {
        final aDist = LocationService.distanceInKm(
          location.latitude,
          location.longitude,
          a.latitude,
          a.longitude,
        );
        final bDist = LocationService.distanceInKm(
          location.latitude,
          location.longitude,
          b.latitude,
          b.longitude,
        );
        return aDist.compareTo(bDist);
      });
      return services;
    }
    throw Exception('Failed to load delivery services');
  },
);

final unifiedSearchProvider = FutureProvider<UnifiedSearchResult>((ref) async {
  final query = ref.watch(homeSearchQueryProvider).trim();
  if (query.isEmpty) {
    return const UnifiedSearchResult();
  }

  final location = await ref.watch(customerLocationProvider.future);
  final uri = Uri(
    path: '/api/search',
    queryParameters: {
      'q': query,
      'lat': location.latitude.toString(),
      'lng': location.longitude.toString(),
    },
  );

  final response = await ApiClient().get(uri.toString(), authenticated: false);
  if (response.statusCode == 200) {
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return UnifiedSearchResult.fromJson(data);
  }
  throw Exception('Failed to search services');
});
