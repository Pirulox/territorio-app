import 'dart:math' as math;
import '../models/run_session.dart';

/// ──────────────────────────────────────────────────────────────────────────────
/// GeoUtils — Geographic and geometric helper algorithms.
/// ──────────────────────────────────────────────────────────────────────────────
/// Contains pure mathematical operations for:
///   1. Haversine distance between two coordinates.
///   2. Planar Shoelace algorithm to compute polygon area in square meters.
///   3. Path buffering: expanding a line path into a closed polygon.
/// ──────────────────────────────────────────────────────────────────────────────
abstract final class GeoUtils {
  static const double _earthRadiusMeters = 6371008.8;

  /// Calculates the distance between two points in meters using the Haversine formula.
  static double distanceBetween(LatLngPoint a, LatLngPoint b) {
    final lat1Rad = a.latitude * math.pi / 180.0;
    final lat2Rad = b.latitude * math.pi / 180.0;
    final deltaLatRad = (b.latitude - a.latitude) * math.pi / 180.0;
    final deltaLonRad = (b.longitude - a.longitude) * math.pi / 180.0;

    final sinLat = math.sin(deltaLatRad / 2.0);
    final sinLon = math.sin(deltaLonRad / 2.0);

    final h = (sinLat * sinLat) +
        math.cos(lat1Rad) * math.cos(lat2Rad) * (sinLon * sinLon);
    return 2.0 * _earthRadiusMeters * math.asin(math.sqrt(h));
  }

  /// Calculates the area of a closed polygon in square meters using Shoelace formula.
  /// Converts LatLng points to local meters using a local projection centered on the centroid.
  static double calculatePolygonArea(List<LatLngPoint> points) {
    if (points.length < 3) return 0.0;

    // Centroid for projection
    double sumLat = 0.0;
    double sumLon = 0.0;
    for (final p in points) {
      sumLat += p.latitude;
      sumLon += p.longitude;
    }
    final centerLat = sumLat / points.length;
    final centerLatRad = centerLat * math.pi / 180.0;

    // LatLng to meters scale factors
    final double metersPerLatDegree = 111132.954 - 559.822 * math.cos(2 * centerLatRad) + 1.175 * math.cos(4 * centerLatRad);
    final double metersPerLonDegree = (math.pi / 180.0) * _earthRadiusMeters * math.cos(centerLatRad);

    // Project points to meters relative to centroid
    final List<math.Point<double>> projected = points.map((p) {
      final x = (p.longitude - sumLon / points.length) * metersPerLonDegree;
      final y = (p.latitude - centerLat) * metersPerLatDegree;
      return math.Point<double>(x, y);
    }).toList();

    // Shoelace formula
    double area = 0.0;
    final int n = projected.length;
    for (int i = 0; i < n; i++) {
      final p1 = projected[i];
      final p2 = projected[(i + 1) % n];
      area += (p1.x * p2.y) - (p2.x * p1.y);
    }

    return (area.abs() / 2.0);
  }

  /// Buffers a path by a given distance in meters, creating a closed polygon wrapping the path.
  static List<LatLngPoint> createBufferPolygon(List<LatLngPoint> route, double bufferMeters) {
    if (route.isEmpty) return [];
    if (route.length == 1) {
      // Return a small square around the single point
      return _createSquareAround(route.first, bufferMeters);
    }

    final List<LatLngPoint> leftPoints = [];
    final List<LatLngPoint> rightPoints = [];

    // Scale factors at average latitude
    double sumLat = 0.0;
    for (final p in route) {
      sumLat += p.latitude;
    }
    final avgLat = sumLat / route.length;
    final avgLatRad = avgLat * math.pi / 180.0;
    final double latDegPerMeter = 1.0 / 111132.954;
    final double lonDegPerMeter = 1.0 / ((math.pi / 180.0) * _earthRadiusMeters * math.cos(avgLatRad));

    for (int i = 0; i < route.length; i++) {
      final current = route[i];

      // Calculate tangent vector
      double dx = 0.0;
      double dy = 0.0;

      if (i == 0) {
        // First point: use vector to next
        final next = route[i + 1];
        dx = (next.longitude - current.longitude) / lonDegPerMeter;
        dy = (next.latitude - current.latitude) / latDegPerMeter;
      } else if (i == route.length - 1) {
        // Last point: use vector from previous
        final prev = route[i - 1];
        dx = (current.longitude - prev.longitude) / lonDegPerMeter;
        dy = (current.latitude - prev.latitude) / latDegPerMeter;
      } else {
        // Intermediate point: average vectors
        final prev = route[i - 1];
        final next = route[i + 1];
        final dx1 = (current.longitude - prev.longitude) / lonDegPerMeter;
        final dy1 = (current.latitude - prev.latitude) / latDegPerMeter;
        final dx2 = (next.longitude - current.longitude) / lonDegPerMeter;
        final dy2 = (next.latitude - current.latitude) / latDegPerMeter;
        dx = (dx1 + dx2) / 2.0;
        dy = (dy1 + dy2) / 2.0;
      }

      final double length = math.sqrt(dx * dx + dy * dy);
      if (length == 0.0) continue;

      // Normalize tangent
      final double tx = dx / length;
      final double ty = dy / length;

      // Normal vector (pointing to the left of direction of motion)
      final double nx = -ty;
      final double ny = tx;

      // Left point offset
      final double leftLon = current.longitude + (nx * bufferMeters * lonDegPerMeter);
      final double leftLat = current.latitude + (ny * bufferMeters * latDegPerMeter);
      leftPoints.add(LatLngPoint(latitude: leftLat, longitude: leftLon));

      // Right point offset
      final double rightLon = current.longitude - (nx * bufferMeters * lonDegPerMeter);
      final double rightLat = current.latitude - (ny * bufferMeters * latDegPerMeter);
      rightPoints.add(LatLngPoint(latitude: rightLat, longitude: rightLon));
    }

    // Combine left points in forward order and right points in reverse order to close the loop
    final List<LatLngPoint> result = [];
    result.addAll(leftPoints);
    result.addAll(rightPoints.reversed);

    // Close the polygon
    if (result.isNotEmpty && (result.first.latitude != result.last.latitude || result.first.longitude != result.last.longitude)) {
      result.add(result.first);
    }

    return result;
  }

  static List<LatLngPoint> _createSquareAround(LatLngPoint center, double radiusMeters) {
    final double latDegPerMeter = 1.0 / 111132.954;
    final double lonDegPerMeter = 1.0 / (_earthRadiusMeters * (math.pi / 180.0) * math.cos(center.latitude * math.pi / 180.0));

    final latOffset = radiusMeters * latDegPerMeter;
    final lonOffset = radiusMeters * lonDegPerMeter;

    final p1 = LatLngPoint(latitude: center.latitude - latOffset, longitude: center.longitude - lonOffset);
    final p2 = LatLngPoint(latitude: center.latitude - latOffset, longitude: center.longitude + lonOffset);
    final p3 = LatLngPoint(latitude: center.latitude + latOffset, longitude: center.longitude + lonOffset);
    final p4 = LatLngPoint(latitude: center.latitude + latOffset, longitude: center.longitude - lonOffset);

    return [p1, p2, p3, p4, p1];
  }
}
