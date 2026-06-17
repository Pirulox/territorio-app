/// ──────────────────────────────────────────────────────────────────────────────
/// TerritoryZone — A geographic polygon "conquered" by the user.
/// ──────────────────────────────────────────────────────────────────────────────

import 'run_session.dart';

class TerritoryZone {
  const TerritoryZone({
    required this.id,
    required this.points,
    required this.conqueredAt,
    required this.runSessionId,
    this.areaSqm = 0,
    this.color = 0xFF00E676,
  });

  /// Unique identifier.
  final String id;

  /// Ordered polygon vertices (closed: first == last).
  final List<LatLngPoint> points;

  /// When this zone was first conquered.
  final DateTime conqueredAt;

  /// The run session that created this zone.
  final String runSessionId;

  /// Area of the polygon in square meters.
  final double areaSqm;

  /// ARGB color for rendering on the map.
  final int color;

  // ── Serialization ────────────────────────────────────────────────────────

  Map<String, dynamic> toJson() => {
    'id': id,
    'points': points.map((p) => p.toJson()).toList(),
    'conqueredAt': conqueredAt.toIso8601String(),
    'runSessionId': runSessionId,
    'areaSqm': areaSqm,
    'color': color,
  };

  factory TerritoryZone.fromJson(Map<String, dynamic> json) => TerritoryZone(
    id: json['id'] as String,
    points: (json['points'] as List)
        .map((e) => LatLngPoint.fromJson(e as Map<String, dynamic>))
        .toList(),
    conqueredAt: DateTime.parse(json['conqueredAt'] as String),
    runSessionId: json['runSessionId'] as String,
    areaSqm: (json['areaSqm'] as num).toDouble(),
    color: json['color'] as int,
  );
}
