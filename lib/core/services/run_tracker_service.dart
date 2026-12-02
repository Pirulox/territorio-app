import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';

import '../models/run_session.dart';
import 'location_service.dart';
import 'storage_service.dart';

enum RunState { idle, countdown, running, paused, finished }

class RunTrackerService extends ChangeNotifier {
  RunTrackerService({
    required this.storageService,
    required this.locationService,
  });

  final StorageService storageService;
  final LocationService locationService;

  RunState _state = RunState.idle;
  RunState get state => _state;

  // Active run session metrics
  String? _currentSessionId;
  DateTime? _startTime;
  Duration _elapsedTime = Duration.zero;
  double _distanceMeters = 0;
  List<LatLngPoint> _routePoints = [];
  double _currentPaceMinKm = 0;
  double _caloriesBurned = 0;

  // Stream subscription & Timer
  StreamSubscription<LocationSample>? _positionSubscription;
  Timer? _timer;
  LocationSample? _lastPosition;

  // Latest GPS fix (recorded or not) and direction of travel, for the live map.
  LocationSample? _currentPosition;
  double? _heading;
  LocationSample? get currentPosition => _currentPosition;
  double? get heading => _heading;
  LatLngPoint? get currentPoint => _currentPosition == null
      ? null
      : LatLngPoint(latitude: _currentPosition!.latitude, longitude: _currentPosition!.longitude);

  // Getters
  String? get currentSessionId => _currentSessionId;
  DateTime? get startTime => _startTime;
  Duration get elapsedTime => _elapsedTime;
  double get distanceMeters => _distanceMeters;
  double get distanceKm => _distanceMeters / 1000.0;
  List<LatLngPoint> get routePoints => _routePoints;
  double get currentPaceMinKm => _currentPaceMinKm;
  double get caloriesBurned => _caloriesBurned;

  /// Starts the countdown.
  void startCountdown() {
    _state = RunState.countdown;
    notifyListeners();
  }

  /// Starts the running session.
  Future<void> startRun() async {
    if (!locationService.isDemoTracking) {
      final hasPermission = await locationService.checkPermission();
      if (!hasPermission) {
        _state = RunState.idle;
        notifyListeners();
        throw Exception('GPS permission required.');
      }
    }

    _state = RunState.running;
    _currentSessionId = const Uuid().v4();
    _startTime = DateTime.now();
    _elapsedTime = Duration.zero;
    _distanceMeters = 0;
    _routePoints = [];
    _currentPaceMinKm = 0;
    _caloriesBurned = 0;
    _lastPosition = null;

    _startTimer();
    _startLocationUpdates();
    notifyListeners();
  }

  /// Pauses the current session.
  void pauseRun() {
    if (_state != RunState.running) return;
    _state = RunState.paused;
    _timer?.cancel();
    // Location keeps streaming so the map still shows where the user is;
    // nothing is recorded while paused.
    _lastPosition = null;
    notifyListeners();
  }

  /// Resumes the paused session.
  void resumeRun() {
    if (_state != RunState.paused) return;
    _state = RunState.running;
    _startTimer();
    if (_positionSubscription == null) _startLocationUpdates();
    notifyListeners();
  }

  /// Stops and completes the session, returning the generated session object.
  Future<RunSession> stopRun({required double territoryGainedSqm}) async {
    if (_state != RunState.running && _state != RunState.paused) {
      throw Exception('No active run session to stop.');
    }

    _state = RunState.finished;
    _timer?.cancel();
    _positionSubscription?.cancel();
    if (locationService.isDemoTracking) locationService.stopDemoTracking();

    final finalSession = RunSession(
      id: _currentSessionId!,
      startTime: _startTime!,
      endTime: DateTime.now(),
      distanceMeters: _distanceMeters,
      elapsedTime: _elapsedTime,
      routePoints: List.unmodifiable(_routePoints),
      avgPaceMinKm: _calculateAveragePace(),
      caloriesBurned: _caloriesBurned,
      territoryGainedSqm: territoryGainedSqm,
    );

    // Save to storage
    await storageService.saveRunSession(finalSession);

    // Update global user stats
    final currentStats = storageService.getUserStats();
    final updatedStats = currentStats.addRun(
      distanceKm: finalSession.distanceKm,
      paceMinKm: finalSession.avgPaceMinKm,
      calories: finalSession.caloriesBurned,
      territorySqm: finalSession.territoryGainedSqm,
      runDate: finalSession.startTime,
    );
    await storageService.saveUserStats(updatedStats);

    _resetTracker();
    notifyListeners();
    return finalSession;
  }

  /// Discards the current session without saving.
  void discardRun() {
    _timer?.cancel();
    _positionSubscription?.cancel();
    if (locationService.isDemoTracking) locationService.stopDemoTracking();
    _resetTracker();
    _state = RunState.idle;
    notifyListeners();
  }

  void _resetTracker() {
    _currentSessionId = null;
    _startTime = null;
    _elapsedTime = Duration.zero;
    _distanceMeters = 0;
    _routePoints = [];
    _currentPaceMinKm = 0;
    _caloriesBurned = 0;
    _lastPosition = null;
    _currentPosition = null;
    _heading = null;
    _positionSubscription = null;
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _elapsedTime += const Duration(seconds: 1);
      _estimateCalories();
      notifyListeners();
    });
  }

  void _startLocationUpdates() {
    _positionSubscription?.cancel();
    _positionSubscription = locationService.getTrackingStream().listen(_onLocation);
  }

  void _onLocation(LocationSample position) {
      _updateLivePosition(position);
      // Always refresh the live marker, even for fixes we won't record.
      if (_state != RunState.running ||
          position.accuracy <= 0 ||
          position.accuracy > LocationService.maxUsableAccuracyMeters) {
        notifyListeners();
        return;
      }

      final point = LatLngPoint(latitude: position.latitude, longitude: position.longitude);

      if (_lastPosition == null) {
        _routePoints.add(point);
        _lastPosition = position;
      } else {
        final double distanceBetween = Geolocator.distanceBetween(
          _lastPosition!.latitude,
          _lastPosition!.longitude,
          position.latitude,
          position.longitude,
        );

        // Filter out GPS jumps / noise (e.g. speed > 35 km/h is unlikely for running)
        final timeDeltaSeconds =
            position.timestamp.difference(_lastPosition!.timestamp).inMilliseconds / 1000.0;
        final speedMps = timeDeltaSeconds > 0 ? distanceBetween / timeDeltaSeconds : 0.0;

        // Ignore sub-metre jitter while standing still.
        if (distanceBetween < 1.0) {
          notifyListeners();
          return;
        }

        if (speedMps < 10.0) { // < 36 km/h
          _distanceMeters += distanceBetween;
          _routePoints.add(point);
          _lastPosition = position;

          // Calculate current pace (min/km) from speed
          if (speedMps > 0.5) {
            final double paceMinKm = 16.6667 / speedMps; // 1000m / (speed m/s * 60)
            // Clamp pace to reasonable limits
            _currentPaceMinKm = paceMinKm.clamp(2.5, 20.0);
          } else {
            _currentPaceMinKm = 0.0;
          }
        }
      }

      notifyListeners();
  }

  /// Tracks the latest fix and the direction of travel. Uses the GPS course
  /// when moving, otherwise the bearing from the previous fix if the user
  /// clearly moved, otherwise keeps the last known heading.
  void _updateLivePosition(LocationSample position) {
    final previous = _currentPosition;
    if (position.heading != null) {
      _heading = position.heading;
    } else if (previous != null) {
      final moved = Geolocator.distanceBetween(
        previous.latitude, previous.longitude, position.latitude, position.longitude);
      if (moved > 3) {
        _heading = Geolocator.bearingBetween(
          previous.latitude, previous.longitude, position.latitude, position.longitude);
      }
    }
    _currentPosition = position;
  }

  double _calculateAveragePace() {
    if (_distanceMeters < 10) return 0.0;
    final km = _distanceMeters / 1000.0;
    final minutes = _elapsedTime.inSeconds / 60.0;
    return minutes / km;
  }

  void _estimateCalories() {
    // Estimating using METs (Metabolic Equivalents) for running.
    // Speed in km/h = (distance / 1000) / (seconds / 3600)
    if (_elapsedTime.inSeconds == 0) return;
    final double hours = _elapsedTime.inSeconds / 3600.0;
    final double speedKmh = distanceKm / hours;

    double met = 1.0; // Rest
    if (speedKmh > 12) {
      met = 12.5; // Running very fast
    } else if (speedKmh > 10) {
      met = 11.0;
    } else if (speedKmh > 8) {
      met = 9.0;
    } else if (speedKmh > 6) {
      met = 7.0; // Slow jogging
    } else if (speedKmh > 4) {
      met = 4.0; // Fast walking
    } else {
      met = 2.0; // Slow walking
    }

    // Calorie formula: MET * weight (kg, assumed 75kg default) * time (hours)
    const double assumedWeight = 75.0;
    _caloriesBurned = met * assumedWeight * hours;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _positionSubscription?.cancel();
    super.dispose();
  }
}
