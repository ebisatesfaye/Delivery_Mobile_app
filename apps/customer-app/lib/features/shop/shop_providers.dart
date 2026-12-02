import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api_client.dart';
import '../../core/location_service.dart';
import '../home/home_models.dart';
import 'shop_model.dart';

final selectedShopCategoryProvider = StateProvider<String>((ref) => 'All');
final shopSearchQueryProvider = StateProvider<String>((ref) => '');
final shopPopularOnlyProvider = StateProvider<bool>((ref) => false);

const List<String> defaultShopCategories = [
  'All',
  'Electronics',
  'Fashion',
  'Home & Kitchen',
  'Beauty',
  'More',
];

const List<PromotionalBannerModel> _fallbackShoppingBanners = [
  PromotionalBannerModel(
    id: 'shop-banner-fallback-1',
    title: 'Shop More,',
    highlightTitle: 'Pay Less',
    subtitle: 'Get your favorite products delivered to your doorstep.',
    ctaText: 'Shop Now',
    imageUrl:
        'https://images.unsplash.com/photo-1607082348824-0a96f2a4b9da?auto=format&fit=crop&q=80&w=800',
    targetType: 'SHOP_CATEGORY',
    targetId: 'All',
  ),
  PromotionalBannerModel(
    id: 'shop-banner-fallback-2',
    title: 'Smart Tech &',
    highlightTitle: 'Electronics',
    subtitle: 'Earbuds, phones & gadgets delivered fast in Nekemte',
    ctaText: 'Browse Tech',
    imageUrl:
        'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?auto=format&fit=crop&q=80&w=800',
    targetType: 'SHOP_CATEGORY',
    targetId: 'Electronics',
  ),
];

final shoppingBannersProvider =
    FutureProvider<List<PromotionalBannerModel>>((ref) async {
  try {
    final response = await ApiClient()
        .get('/api/banners?placement=SHOPPING', authenticated: false);
    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body) as List;
      final banners = data
          .map((e) => PromotionalBannerModel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (banners.isNotEmpty) return banners;
    }
  } catch (_) {}
  return _fallbackShoppingBanners;
});

final shopCategoriesProvider = FutureProvider<List<String>>((ref) async {
  try {
    final response =
        await ApiClient().get('/api/shop/categories', authenticated: false);
    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body) as List;
      final categories = data.map((e) => e.toString()).toList();
      if (categories.isNotEmpty) return categories;
    }
  } catch (_) {}
  return defaultShopCategories;
});

final shopProductsProvider = FutureProvider<List<ShopProductModel>>((ref) async {
  final category = ref.watch(selectedShopCategoryProvider);
  final search = ref.watch(shopSearchQueryProvider).trim();
  final location = await ref.watch(customerLocationProvider.future);

  final params = <String, String>{
    'lat': location.latitude.toString(),
    'lng': location.longitude.toString(),
  };
  if (category.isNotEmpty && category != 'All') {
    params['category'] = category;
  }
  if (search.isNotEmpty) {
    params['search'] = search;
  }

  final path = Uri(path: '/api/shop/products', queryParameters: params).toString();
  final response = await ApiClient().get(path, authenticated: false);

  if (response.statusCode == 200) {
    final List data = jsonDecode(response.body) as List;
    return data
        .map((e) => ShopProductModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  String message = 'Failed to load products';
  try {
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (body['error'] is String) message = body['error'] as String;
  } catch (_) {}
  throw Exception(message);
});
