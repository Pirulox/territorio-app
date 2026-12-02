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

  static const double maxClosureDistanceMeters = 35.0;
  static const double minClaimableAreaSqm = 250.0;

  /// Creates a new territory polygon from a raw GPS running path.
  Future<TerritoryZone> conquerNewZone({
    required String runSessionId,
    required List<LatLngPoint> routePoints,
  }) async {
    if (routePoints.length < 4) {
      throw Exception('A route needs at least four points to claim territory.');
    }

    final closureDistance = GeoUtils.distanceBetween(
      routePoints.first,
      routePoints.last,
    );
    if (closureDistance > maxClosureDistanceMeters) {
      throw Exception('Close your route before claiming territory.');
    }

    final polygonPoints = List<LatLngPoint>.from(routePoints);
    if (polygonPoints.first.latitude != polygonPoints.last.latitude ||
        polygonPoints.first.longitude != polygonPoints.last.longitude) {
      polygonPoints.add(polygonPoints.first);
    }

    final double areaSqm = GeoUtils.calculatePolygonArea(polygonPoints);
    if (areaSqm < minClaimableAreaSqm) {
      throw Exception('The closed area is too small to claim.');
    }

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
