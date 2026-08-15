import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

/// Result of a location lookup.
class LocationResult {
  const LocationResult({
    this.latitude,
    this.longitude,
    this.address,
    this.error,
  });

  final double? latitude;
  final double? longitude;

  /// Human-readable place/address from reverse geocoding, e.g.
  /// "Federal Polytechnic Ede, Osun". Null if it could not be resolved.
  final String? address;

  final String? error;

  bool get isSuccess => latitude != null && longitude != null;
}

/// Thin wrapper around `geolocator` + `geocoding` that handles permission
/// requests, reverse-geocodes the coordinates into a readable address, and
/// returns a friendly result instead of throwing.
class LocationService {
  Future<LocationResult> getCurrentLocation() async {
    try {
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationResult(error: 'Location services are disabled.');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return const LocationResult(error: 'Location permission denied.');
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult(
          error: 'Location permission permanently denied. Enable it in settings.',
        );
      }

      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final String? address = await _reverseGeocode(
        position.latitude,
        position.longitude,
      );

      return LocationResult(
        latitude: position.latitude,
        longitude: position.longitude,
        address: address,
      );
    } catch (e) {
      return LocationResult(error: 'Could not get location: $e');
    }
  }

  /// Turns coordinates into a short, readable place description. Never throws —
  /// returns null if geocoding is unavailable (e.g. no network).
  Future<String?> _reverseGeocode(double lat, double lng) async {
    try {
      final List<Placemark> marks = await placemarkFromCoordinates(lat, lng);
      if (marks.isEmpty) return null;
      final Placemark p = marks.first;

      // Build "Place, Area, City" from whichever fields are present.
      final List<String> parts = <String>[
        if ((p.name ?? '').isNotEmpty && p.name != p.street) p.name!,
        if ((p.street ?? '').isNotEmpty) p.street!,
        if ((p.subLocality ?? '').isNotEmpty) p.subLocality!,
        if ((p.locality ?? '').isNotEmpty) p.locality!,
        if ((p.administrativeArea ?? '').isNotEmpty) p.administrativeArea!,
      ];

      // De-duplicate while preserving order, then keep it short.
      final List<String> seen = <String>[];
      for (final String part in parts) {
        if (!seen.contains(part)) seen.add(part);
      }
      if (seen.isEmpty) return null;
      return seen.take(3).join(', ');
    } catch (_) {
      return null;
    }
  }
}
