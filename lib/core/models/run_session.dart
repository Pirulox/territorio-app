/// ──────────────────────────────────────────────────────────────────────────────
/// RunSession — Immutable snapshot of a completed (or in‑progress) run.
/// ──────────────────────────────────────────────────────────────────────────────

class LatLngPoint {
  const LatLngPoint({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
  };

  factory LatLngPoint.fromJson(Map<String, dynamic> json) => LatLngPoint(
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
  );
}

class RunSession {
  const RunSession({
    required this.id,
    required this.startTime,
    this.endTime,
    this.distanceMeters = 0,
    this.elapsedTime = Duration.zero,
    this.routePoints = const [],
    this.avgPaceMinKm = 0,
    this.caloriesBurned = 0,
    this.territoryGainedSqm = 0,
  });

  /// Unique identifier (UUID v4).
  final String id;

  /// When the user pressed "Start".
  final DateTime startTime;

  /// When the user pressed "Stop" — null while running.
  final DateTime? endTime;

  /// Total distance covered in meters.
  final double distanceMeters;

  /// Total elapsed active time (pauses excluded).
  final Duration elapsedTime;

  /// Ordered list of GPS coordinates recorded during the run.
  final List<LatLngPoint> routePoints;

  /// Average pace in minutes per kilometer.
  final double avgPaceMinKm;

  /// Estimated calories burned.
  final double caloriesBurned;

  /// Square meters of new territory gained from this run.
  final double territoryGainedSqm;

  // ── Convenience getters ──────────────────────────────────────────────────

  double get distanceKm => distanceMeters / 1000;
  bool get isCompleted => endTime != null;

  // ── Serialization ────────────────────────────────────────────────────────

  Map<String, dynamic> toJson() => {
    'id': id,
    'startTime': startTime.toIso8601String(),
    'endTime': endTime?.toIso8601String(),
    'distanceMeters': distanceMeters,
    'elapsedTimeMs': elapsedTime.inMilliseconds,
    'routePoints': routePoints.map((p) => p.toJson()).toList(),
    'avgPaceMinKm': avgPaceMinKm,
    'caloriesBurned': caloriesBurned,
    'territoryGainedSqm': territoryGainedSqm,
  };

  factory RunSession.fromJson(Map<String, dynamic> json) => RunSession(
    id: json['id'] as String,
    startTime: DateTime.parse(json['startTime'] as String),
    endTime: json['endTime'] != null
        ? DateTime.parse(json['endTime'] as String)
        : null,
    distanceMeters: (json['distanceMeters'] as num).toDouble(),
    elapsedTime: Duration(milliseconds: json['elapsedTimeMs'] as int),
    routePoints: (json['routePoints'] as List)
        .map((e) => LatLngPoint.fromJson(e as Map<String, dynamic>))
        .toList(),
    avgPaceMinKm: (json['avgPaceMinKm'] as num).toDouble(),
    caloriesBurned: (json['caloriesBurned'] as num).toDouble(),
    territoryGainedSqm: (json['territoryGainedSqm'] as num).toDouble(),
  );

  RunSession copyWith({
    String? id,
    DateTime? startTime,
    DateTime? endTime,
    double? distanceMeters,
    Duration? elapsedTime,
    List<LatLngPoint>? routePoints,
    double? avgPaceMinKm,
    double? caloriesBurned,
    double? territoryGainedSqm,
  }) {
    return RunSession(
      id: id ?? this.id,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      elapsedTime: elapsedTime ?? this.elapsedTime,
      routePoints: routePoints ?? this.routePoints,
      avgPaceMinKm: avgPaceMinKm ?? this.avgPaceMinKm,
      caloriesBurned: caloriesBurned ?? this.caloriesBurned,
      territoryGainedSqm: territoryGainedSqm ?? this.territoryGainedSqm,
    );
  }
}
