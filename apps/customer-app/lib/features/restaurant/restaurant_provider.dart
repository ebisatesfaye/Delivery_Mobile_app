import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/location_service.dart';
import '../../core/api_client.dart';
import 'restaurant_model.dart';

// Neighborhood selection provider
final selectedNeighborhoodProvider = StateProvider<String>((ref) => 'All');

// Search query provider
final searchQueryProvider = StateProvider<String>((ref) => '');

// Restaurant list provider fetching from backend
final restaurantsProvider = FutureProvider<List<Restaurant>>((ref) async {
  final neighborhood = ref.watch(selectedNeighborhoodProvider);
  final search = ref.watch(searchQueryProvider);
  final location = await ref.watch(customerLocationProvider.future);

  final params = <String, String>{
    'lat': location.latitude.toString(),
    'lng': location.longitude.toString(),
  };
  if (neighborhood != 'All') {
    params['neighborhood'] = neighborhood;
  }
  if (search.isNotEmpty) {
    params['search'] = search;
  }

  final path = Uri(path: '/api/restaurants', queryParameters: params).toString();
  final response = await ApiClient().get(path, authenticated: false);

  if (response.statusCode == 200) {
    final List data = jsonDecode(response.body);
    final restaurants = data.map((json) => Restaurant.fromJson(json)).toList();
    restaurants.sort((a, b) {
      final aDistance = LocationService.distanceInKm(
        location.latitude,
        location.longitude,
        a.latitude,
        a.longitude,
      );
      final bDistance = LocationService.distanceInKm(
        location.latitude,
        location.longitude,
        b.latitude,
        b.longitude,
      );
      return aDistance.compareTo(bDistance);
    });
    return restaurants;
  } else {
    throw Exception('Failed to load restaurants');
  }
});

// Single restaurant details provider
final restaurantDetailsProvider = FutureProvider.family<Restaurant, String>((
  ref,
  id,
) async {
  final response = await ApiClient().get(
    '/api/restaurants/$id',
    authenticated: false,
  );

  if (response.statusCode == 200) {
    final data = jsonDecode(response.body);
    return Restaurant.fromJson(data);
  } else {
    throw Exception('Failed to load restaurant details');
  }
});
