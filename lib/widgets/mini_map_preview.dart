import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../app/theme.dart';
import '../core/models/run_session.dart';
import '../core/models/territory_zone.dart';

class MiniMapPreview extends StatelessWidget {
  const MiniMapPreview({
    super.key,
    this.routePoints = const [],
    this.conqueredZones = const [],
    this.center,
    this.height = 180.0,
  });

  final List<LatLngPoint> routePoints;
  final List<TerritoryZone> conqueredZones;
  final LatLngPoint? center;
  final double height;

  @override
  Widget build(BuildContext context) {
    // Determine map center
    LatLng mapCenter;
    double mapZoom = 14.0;

    if (center != null) {
      mapCenter = LatLng(center!.latitude, center!.longitude);
    } else if (routePoints.isNotEmpty) {
      // Center on the middle of the route
      final midPoint = routePoints[routePoints.length ~/ 2];
      mapCenter = LatLng(midPoint.latitude, midPoint.longitude);
      mapZoom = 15.0;
    } else if (conqueredZones.isNotEmpty && conqueredZones.first.points.isNotEmpty) {
      final midPoint = conqueredZones.first.points[conqueredZones.first.points.length ~/ 2];
      mapCenter = LatLng(midPoint.latitude, midPoint.longitude);
    } else {
      // Default: Madrid, Spain centroid (or user's default city)
      mapCenter = const LatLng(40.416775, -3.703790);
      mapZoom = 12.0;
    }

    // Build Polygons for Conquered Zones
    final List<Polygon> polygons = conqueredZones.map((zone) {
      return Polygon(
        points: zone.points.map((p) => LatLng(p.latitude, p.longitude)).toList(),
        color: Color(zone.color).withAlpha(80),
        borderColor: Color(zone.color),
        borderStrokeWidth: 1.5,
        isFilled: true,
      );
    }).toList();

    // Build Polylines for current route
    final List<Polyline> polylines = [];
    if (routePoints.isNotEmpty) {
      polylines.add(
        Polyline(
          points: routePoints.map((p) => LatLng(p.latitude, p.longitude)).toList(),
          color: TerritorioColors.primary,
          strokeWidth: 4.0,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: height,
        color: TerritorioColors.surface,
        child: Stack(
          children: [
            // Dark map theme
            FlutterMap(
              options: MapOptions(
                initialCenter: mapCenter,
                initialZoom: mapZoom,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.none, // Disable all gestures
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
                  subdomains: const ['a', 'b', 'c', 'd'],
                  userAgentPackageName: 'com.example.territorio_app',
                ),
                if (polygons.isNotEmpty)
                  PolygonLayer(polygons: polygons),
                if (polylines.isNotEmpty)
                  PolylineLayer(polylines: polylines),
              ],
            ),
            // Non-interactive gradient overlay
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withAlpha(50),
                        Colors.transparent,
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
