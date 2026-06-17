import 'dart:async';
import 'package:geolocator/geolocator.dart';

/// ──────────────────────────────────────────────────────────────────────────────
/// LocationService — GPS & Location Utilities.
/// ──────────────────────────────────────────────────────────────────────────────
/// Wraps the Geolocator API to handle:
///   1. Check and request GPS permissions.
///   2. Fetch current user location.
///   3. Stream position updates with customized distance filters and accuracy.
/// ──────────────────────────────────────────────────────────────────────────────
class LocationService {
  /// Check if location services are enabled and if we have permissions.
  Future<bool> checkPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Test if location services are enabled.
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }

  /// Get the current user location.
  Future<Position> getCurrentLocation() async {
    final hasPermission = await checkPermission();
    if (!hasPermission) {
      throw Exception('Location permission not granted or services disabled.');
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 5),
        ),
      );
    } catch (e) {
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        return lastKnown;
      }
      rethrow;
    }
  }

  /// Get location stream with custom filters (e.g. 5m interval) for tracking.
  Stream<Position> getPositionStream({
    int distanceFilter = 5,
    LocationAccuracy accuracy = LocationAccuracy.high,
  }) {
    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5, // Minimum distance (in meters) before update is fired
    );

    return Geolocator.getPositionStream(locationSettings: locationSettings);
  }
}
