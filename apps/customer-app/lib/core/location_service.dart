import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

enum LocationTrackingStatus {
  gpsActive,
  permissionDenied,
  serviceDisabled,
  manualSelection,
}

class NekemteArea {
  final String name;
  final double latitude;
  final double longitude;

  const NekemteArea({
    required this.name,
    required this.latitude,
    required this.longitude,
  });
}

const List<NekemteArea> nekemteAreas = [
  NekemteArea(name: 'Nekemte', latitude: 9.0900, longitude: 36.5500),
  NekemteArea(name: 'Bake Jama', latitude: 9.0892, longitude: 36.5515),
  NekemteArea(name: 'Burka Jato', latitude: 9.0914, longitude: 36.5538),
  NekemteArea(name: 'Cheleleki', latitude: 9.0931, longitude: 36.5476),
  NekemteArea(name: 'Darge', latitude: 9.0865, longitude: 36.5449),
  NekemteArea(name: 'Keso', latitude: 9.0950, longitude: 36.5520),
  NekemteArea(name: 'Komto', latitude: 9.0830, longitude: 36.5610),
  NekemteArea(name: 'Kumsa Moroda', latitude: 9.0840, longitude: 36.5585),
];

class CustomerLocation {
  final double latitude;
  final double longitude;
  final bool isFallback;
  final String areaName;
  final LocationTrackingStatus trackingStatus;

  const CustomerLocation({
    required this.latitude,
    required this.longitude,
    this.isFallback = false,
    this.areaName = 'Nekemte',
    this.trackingStatus = LocationTrackingStatus.gpsActive,
  });

  static const nekemteCenter = CustomerLocation(
    latitude: 9.0900,
    longitude: 36.5500,
    isFallback: true,
    areaName: 'Nekemte',
    trackingStatus: LocationTrackingStatus.permissionDenied,
  );
}

class LocationService {
  Future<CustomerLocation> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const CustomerLocation(
          latitude: 9.0900,
          longitude: 36.5500,
          isFallback: true,
          areaName: 'Nekemte',
          trackingStatus: LocationTrackingStatus.serviceDisabled,
        );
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
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.high),
      );

      final nearestArea = _nearestNekemteArea(
        position.latitude,
        position.longitude,
      );

      return CustomerLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        isFallback: false,
        areaName: nearestArea,
        trackingStatus: LocationTrackingStatus.gpsActive,
      );
    } catch (_) {
      return CustomerLocation.nekemteCenter;
    }
  }

  static String _nearestNekemteArea(double lat, double lng) {
    // If far outside Nekemte, default cleanly to Nekemte label; otherwise show closest area or Nekemte.
    final centerDist = distanceInKm(lat, lng, 9.0900, 36.5500);
    if (centerDist > 25) return 'Nekemte';
    return 'Nekemte';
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
    final lat2 = _toRadians(toLongitude);

    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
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

/// Optional manual location override chosen by the user when GPS is denied or changed.
final manualLocationProvider = StateProvider<CustomerLocation?>((ref) => null);

final customerLocationProvider = FutureProvider<CustomerLocation>((ref) async {
  final manual = ref.watch(manualLocationProvider);
  if (manual != null) {
    return manual;
  }
  return ref.read(locationServiceProvider).getCurrentLocation();
});
