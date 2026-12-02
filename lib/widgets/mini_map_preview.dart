import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../app/theme.dart';
import '../core/models/run_session.dart';
import '../core/models/territory_zone.dart';
import 'user_location_marker.dart';

class MiniMapPreview extends StatefulWidget {
  const MiniMapPreview({
    super.key,
    this.routePoints = const [],
    this.conqueredZones = const [],
    this.center,
    this.followPoint,
    this.followHeading,
    this.followAccuracy,
    this.height = 180.0,
  });

  final List<LatLngPoint> routePoints;
  final List<TerritoryZone> conqueredZones;
  final LatLngPoint? center;
  /// Live user position: the map follows it and shows a navigation arrow.
  final LatLngPoint? followPoint;

  /// Direction of travel in degrees (0 = north), or null if unknown.
  final double? followHeading;

  /// GPS accuracy in metres, drawn as a halo around the marker.
  final double? followAccuracy;
  final double height;

  @override
  State<MiniMapPreview> createState() => _MiniMapPreviewState();
}

class _MiniMapPreviewState extends State<MiniMapPreview>
    with TickerProviderStateMixin {
  final MapController _mapController = MapController();
  late final SmoothLocationAnimator _animator;
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();
    _animator = SmoothLocationAnimator(
      vsync: this,
      onTick: (position, heading) {
        if (!mounted) return;
        setState(() {});
        // Keep the camera locked on the user, like Google Maps navigation.
        if (_mapReady) _mapController.move(position, 17);
      },
    );
    final point = widget.followPoint;
    if (point != null) {
      _animator.update(LatLng(point.latitude, point.longitude), heading: widget.followHeading);
    }
  }

  @override
  void didUpdateWidget(covariant MiniMapPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    final point = widget.followPoint;
    if (point == null) {
      if (oldWidget.followPoint != null) _animator.reset();
      return;
    }
    final old = oldWidget.followPoint;
    final moved = old == null ||
        old.latitude != point.latitude ||
        old.longitude != point.longitude;
    if (moved || widget.followHeading != oldWidget.followHeading) {
      _animator.update(LatLng(point.latitude, point.longitude), heading: widget.followHeading);
    }
  }

  @override
  void dispose() {
    _animator.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Determine map center
    LatLng mapCenter;
    double mapZoom = 14.0;

    final livePosition = _animator.position;
    if (livePosition != null) {
      mapCenter = livePosition;
      mapZoom = 17.0;
    } else if (widget.center != null) {
      mapCenter = LatLng(widget.center!.latitude, widget.center!.longitude);
    } else if (widget.routePoints.isNotEmpty) {
      // Center on the middle of the route
      final midPoint = widget.routePoints[widget.routePoints.length ~/ 2];
      mapCenter = LatLng(midPoint.latitude, midPoint.longitude);
      mapZoom = 15.0;
    } else if (widget.conqueredZones.isNotEmpty && widget.conqueredZones.first.points.isNotEmpty) {
      final midPoint = widget.conqueredZones.first.points[widget.conqueredZones.first.points.length ~/ 2];
      mapCenter = LatLng(midPoint.latitude, midPoint.longitude);
    } else {
      // Default: Zaragoza, Spain pilot city
      mapCenter = const LatLng(41.6488, -0.8891);
      mapZoom = 12.0;
    }

    // Build Polygons for Conquered Zones
    final List<Polygon> polygons = widget.conqueredZones.map((zone) {
      return Polygon(
        points: zone.points.map((p) => LatLng(p.latitude, p.longitude)).toList(),
        color: Color(zone.color).withAlpha(80),
        borderColor: Color(zone.color),
        borderStrokeWidth: 1.5,
      );
    }).toList();

    // Build Polylines for current route
    final List<Polyline> polylines = [];
    if (widget.routePoints.isNotEmpty) {
      final routeLatLngs =
          widget.routePoints.map((p) => LatLng(p.latitude, p.longitude)).toList();
      // Extend the trail to the animated marker so it doesn't lag behind.
      if (livePosition != null) routeLatLngs.add(livePosition);
      polylines.add(
        Polyline(
          points: routeLatLngs,
          color: TerritorioColors.primary,
          strokeWidth: 4.0,
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: TerritorioColors.primary.withAlpha(50),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: TerritorioColors.primary.withAlpha(20),
            blurRadius: 12.0,
            spreadRadius: 2.0,
          ),
          BoxShadow(
            color: Colors.black.withAlpha(80),
            blurRadius: 8.0,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: widget.height,
          child: Stack(
            children: [
              // Light, high-contrast map so the territory is easy to read.
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: mapCenter,
                  initialZoom: mapZoom,
                  onMapReady: () => _mapReady = true,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none, // Disable all gestures
                  ),
                ),
                children: [
                  TileLayer(
                    // CARTO basemaps now require an API key; OSM tiles are free.
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.territorio_app',
                  ),
                  if (polygons.isNotEmpty)
                    PolygonLayer(polygons: polygons),
                  if (polylines.isNotEmpty)
                    PolylineLayer(polylines: polylines),
                  if (livePosition != null && widget.followAccuracy != null)
                    CircleLayer(
                      circles: [buildAccuracyCircle(livePosition, widget.followAccuracy!)],
                    ),
                  if (livePosition != null)
                    MarkerLayer(
                      markers: [
                        buildUserLocationMarker(livePosition, heading: _animator.heading),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
