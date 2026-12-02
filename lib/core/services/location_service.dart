import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

class LocationSample {
  const LocationSample({
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    required this.accuracy,
    this.heading,
    this.speed = 0,
  });

  factory LocationSample.fromPosition(Position position) => LocationSample(
        latitude: position.latitude,
        longitude: position.longitude,
        timestamp: position.timestamp,
        accuracy: position.accuracy,
        // The GPS course is only meaningful while moving.
        heading: position.speed > 0.5 && position.heading >= 0 ? position.heading : null,
        speed: position.speed < 0 ? 0 : position.speed,
      );

  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final double accuracy;

  /// Direction of travel in degrees (0 = north, clockwise), or null if unknown.
  final double? heading;

  /// Speed in m/s.
  final double speed;
}

/// ──────────────────────────────────────────────────────────────────────────────
/// LocationService — GPS & Location Utilities.
/// ──────────────────────────────────────────────────────────────────────────────
/// Wraps the Geolocator API to handle:
///   1. Check and request GPS permissions.
///   2. Fetch current user location.
///   3. Stream position updates with customized distance filters and accuracy.
/// ──────────────────────────────────────────────────────────────────────────────
class LocationService {
  static const double maxUsableAccuracyMeters = 35;
  final _demoController = StreamController<LocationSample>.broadcast();
  Timer? _demoTimer;
  bool _isDemoTracking = false;
  int _demoIndex = 0;

  bool get isDemoTracking => _isDemoTracking;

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

  /// Get a fresh, accurate user location. A stale cached coordinate is not a
  /// suitable fallback for centering a live map, so callers can present a
  /// useful retry state instead of silently jumping to an old location.
  Future<Position> getCurrentLocation() async {
    final hasPermission = await checkPermission();
    if (!hasPermission) {
      throw Exception('Location permission not granted or services disabled.');
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }

  bool isUsablePosition(Position position) =>
      position.accuracy > 0 && position.accuracy <= maxUsableAccuracyMeters;

  /// Platform-tuned settings for live navigation-style tracking: a fix about
  /// every second, no distance throttling, best accuracy for fitness.
  LocationSettings _liveSettings({required bool background}) {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 0,
        intervalDuration: const Duration(seconds: 1),
        // Keeps GPS alive with the screen off during a run.
        foregroundNotificationConfig: background
            ? const ForegroundNotificationConfig(
                notificationTitle: 'Territorio',
                notificationText: 'Registrando tu carrera',
                enableWakeLock: true,
                setOngoing: true,
              )
            : null,
      );
    }
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS)) {
      return AppleSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 0,
        activityType: ActivityType.fitness,
        pauseLocationUpdatesAutomatically: false,
        allowBackgroundLocationUpdates: background,
        showBackgroundLocationIndicator: background,
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 0,
    );
  }

  /// Every GPS fix (including imprecise ones) for showing the user's position
  /// live on a map. Callers decide what accuracy is good enough to record.
  Stream<LocationSample> getLiveStream({bool background = false}) {
    if (_isDemoTracking) return _demoController.stream;
    return Geolocator.getPositionStream(
      locationSettings: _liveSettings(background: background),
    ).map(LocationSample.fromPosition);
  }

  /// Stream used during an active run.
  Stream<LocationSample> getTrackingStream() => getLiveStream(background: true);

  void startDemoTracking() {
    stopDemoTracking();
    _isDemoTracking = true;
    _demoIndex = 0;
    final route = _buildZaragozaDemoRoute();
    _demoTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final point = route[_demoIndex];
      final next = route[(_demoIndex + 1) % route.length];
      _demoController.add(LocationSample(
        latitude: point.$1,
        longitude: point.$2,
        timestamp: DateTime.now(),
        accuracy: 5,
        heading: Geolocator.bearingBetween(point.$1, point.$2, next.$1, next.$2),
        speed: 3,
      ));
      _demoIndex = (_demoIndex + 1) % route.length;
    });
  }

  void stopDemoTracking() {
    _demoTimer?.cancel();
    _demoTimer = null;
    _isDemoTracking = false;
  }

  List<(double, double)> _buildZaragozaDemoRoute() {
    const corners = <(double, double)>[
      (41.65658, -0.88143),
      (41.65703, -0.88031),
      (41.65629, -0.87946),
      (41.65578, -0.88054),
      (41.65658, -0.88143),
    ];
    const stepsPerSide = 20;
    final route = <(double, double)>[];
    for (var side = 0; side < corners.length - 1; side++) {
      final start = corners[side];
      final end = corners[side + 1];
      for (var step = 0; step < stepsPerSide; step++) {
        final progress = step / stepsPerSide;
        route.add((
          start.$1 + ((end.$1 - start.$1) * progress),
          start.$2 + ((end.$2 - start.$2) * progress),
        ));
      }
    }
    route.add(corners.last);
    return route;
  }
}
