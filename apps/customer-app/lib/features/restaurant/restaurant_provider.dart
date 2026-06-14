import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  
  String path = '/api/restaurants?';
  if (neighborhood != 'All') {
    path += 'neighborhood=$neighborhood&';
  }
  if (search.isNotEmpty) {
    path += 'search=${Uri.encodeComponent(search)}&';
  }

  final response = await ApiClient().get(path, authenticated: false);
  
  if (response.statusCode == 200) {
    final List data = jsonDecode(response.body);
    return data.map((json) => Restaurant.fromJson(json)).toList();
  } else {
    throw Exception('Failed to load restaurants');
  }
});

// Single restaurant details provider
final restaurantDetailsProvider = FutureProvider.family<Restaurant, String>((ref, id) async {
  final response = await ApiClient().get('/api/restaurants/$id', authenticated: false);
  
  if (response.statusCode == 200) {
    final data = jsonDecode(response.body);
    return Restaurant.fromJson(data);
  } else {
    throw Exception('Failed to load restaurant details');
  }
});
