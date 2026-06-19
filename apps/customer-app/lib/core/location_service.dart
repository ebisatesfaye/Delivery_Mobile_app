import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

class CustomerLocation {
  final double latitude;
  final double longitude;
  final bool isFallback;

  const CustomerLocation({
    required this.latitude,
    required this.longitude,
    this.isFallback = false,
  });

  static const nekemteCenter = CustomerLocation(
    latitude: 9.0900,
    longitude: 36.5500,
    isFallback: true,
  );
}

class LocationService {
  Future<CustomerLocation> getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return CustomerLocation.nekemteCenter;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return CustomerLocation.nekemteCenter;
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );

    return CustomerLocation(
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }

  static double distanceInKm(
    double fromLatitude,
    double fromLongitude,
    double toLatitude,
    double toLongitude,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = _toRadians(toLatitude - fromLatitude);
    final dLon = _toRadians(toLongitude - fromLongitude);
    final lat1 = _toRadians(fromLatitude);
    final lat2 = _toRadians(toLatitude);

    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  static double _toRadians(double degree) => degree * math.pi / 180;
}

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

final customerLocationProvider = FutureProvider<CustomerLocation>((ref) async {
  return ref.read(locationServiceProvider).getCurrentLocation();
});
