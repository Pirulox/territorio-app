import 'dart:math';
import '../models/run_session.dart';
import '../models/territory_zone.dart';
import '../utils/geo_utils.dart';
import 'storage_service.dart';

/// ──────────────────────────────────────────────────────────────────────────────
/// TerritoryService — Handles territorial mechanics and geometry processing.
/// ──────────────────────────────────────────────────────────────────────────────
/// Coordinates conversion from raw GPS coordinates to visual territory polygons.
/// Merges overlapping zones (approximation) and tracks total visual area.
/// ──────────────────────────────────────────────────────────────────────────────
class TerritoryService {
  TerritoryService({required this.storageService});

  final StorageService storageService;

  // Buffer distance around the running route path (in meters).
  // A runner "claims" a 25-meter swath on both sides of their track.
  static const double bufferRadiusMeters = 25.0;

  /// Creates a new territory polygon from a raw GPS running path.
  Future<TerritoryZone> conquerNewZone({
    required String runSessionId,
    required List<LatLngPoint> routePoints,
  }) async {
    if (routePoints.isEmpty) {
      throw Exception('Cannot conquer territory with an empty route.');
    }

    // Generate buffer polygon around the track points
    final List<LatLngPoint> polygonPoints = GeoUtils.createBufferPolygon(
      routePoints,
      bufferRadiusMeters,
    );

    // Calculate area of the newly claimed swath
    final double areaSqm = GeoUtils.calculatePolygonArea(polygonPoints);

    // Randomize a color slightly from our theme primary color range to give variety
    final random = Random();
    // Generate a shade of electric green/blue
    final List<int> greenShades = [
      0xFF00E676, // Bright electric green
      0xFF00C853, // Darker emerald green
      0xFF00B0FF, // Electric cyan
      0xFF64FFDA, // Mint/teal
    ];
    final color = greenShades[random.nextInt(greenShades.length)];

    final newZone = TerritoryZone(
      id: runSessionId, // One zone per running session
      points: polygonPoints,
      conqueredAt: DateTime.now(),
      runSessionId: runSessionId,
      areaSqm: areaSqm,
      color: color,
    );

    // Persist the new zone
    await storageService.saveTerritoryZone(newZone);

    return newZone;
  }

  /// Calculates total accumulated territory area in square meters.
  /// (Simplified sum of individual zone areas. For visual feedback, overlaps are resolved on rendering).
  double getTotalTerritoryAreaSqm() {
    final zones = storageService.getAllTerritoryZones();
    return zones.fold(0.0, (sum, zone) => sum + zone.areaSqm);
  }

  /// Fetch all conquered territory zones from local database.
  List<TerritoryZone> getConqueredZones() {
    return storageService.getAllTerritoryZones();
  }

  /// Reset all conquered territories.
  Future<void> clearTerritories() async {
    final zones = storageService.getAllTerritoryZones();
    for (final zone in zones) {
      await storageService.deleteTerritoryZone(zone.id);
    }
  }
}
