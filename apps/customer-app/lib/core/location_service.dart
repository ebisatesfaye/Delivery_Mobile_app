import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

enum LocationTrackingStatus { gpsActive, permissionDenied, serviceDisabled }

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
  /// Reads the current location when permission has already been granted.
  /// This method never opens the system permission prompt.
  Future<CustomerLocation> getCurrentLocation() =>
      _getCurrentLocation(requestPermission: false);

  /// Requests permission and reads the location for the required startup flow
  /// or an explicit location refresh.
  Future<CustomerLocation> requestCurrentLocation() =>
      _getCurrentLocation(requestPermission: true);

  Future<bool> isPermissionPermanentlyDenied() async {
    return await Geolocator.checkPermission() ==
        LocationPermission.deniedForever;
  }

  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  Future<CustomerLocation> _getCurrentLocation({
    required bool requestPermission,
  }) async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && requestPermission) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return CustomerLocation.nekemteCenter;
      }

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

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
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
    final centerDist = distanceInKm(lat, lng, 9.0900, 36.5500);
    if (centerDist > 25) return 'Nekemte';

    var nearestArea = nekemteAreas.first;
    var nearestDistance = distanceInKm(
      lat,
      lng,
      nearestArea.latitude,
      nearestArea.longitude,
    );
    for (final area in nekemteAreas.skip(1)) {
      final distance = distanceInKm(lat, lng, area.latitude, area.longitude);
      if (distance < nearestDistance) {
        nearestArea = area;
        nearestDistance = distance;
      }
    }
    return nearestArea.name;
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

/// Holds the latest result from the mandatory GPS location flow.
final selectedCustomerLocationProvider = StateProvider<CustomerLocation?>(
  (ref) => null,
);

final customerLocationProvider = FutureProvider<CustomerLocation>((ref) async {
  final selectedLocation = ref.watch(selectedCustomerLocationProvider);
  if (selectedLocation != null) {
    return selectedLocation;
  }
  return ref.read(locationServiceProvider).getCurrentLocation();
});
