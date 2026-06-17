import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/services/location_service.dart';
import '../../core/services/territory_service.dart';
import '../../core/services/settings_provider.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/texts.dart';

class TerritoryMapScreen extends StatefulWidget {
  const TerritoryMapScreen({super.key});

  @override
  State<TerritoryMapScreen> createState() => _TerritoryMapScreenState();
}

class _TerritoryMapScreenState extends State<TerritoryMapScreen> {
  final MapController _mapController = MapController();
  LatLng _mapCenter = const LatLng(40.416775, -3.703790); // Default Madrid
  double _zoom = 13.0;
  bool _isLoadingLocation = false;

  @override
  void initState() {
    super.initState();
    _centerOnCurrentLocation();
  }

  Future<void> _centerOnCurrentLocation() async {
    setState(() => _isLoadingLocation = true);
    try {
      final locationService = Provider.of<LocationService>(context, listen: false);
      final position = await locationService.getCurrentLocation();
      final newLatLng = LatLng(position.latitude, position.longitude);

      setState(() {
        _mapCenter = newLatLng;
        _zoom = 14.5;
        _isLoadingLocation = false;
      });

      _mapController.move(newLatLng, 14.5);
    } catch (e) {
      debugPrint('Error centering map: $e');
      setState(() => _isLoadingLocation = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final territoryService = Provider.of<TerritoryService>(context);
    final zones = territoryService.getConqueredZones();
    final totalAreaSqm = territoryService.getTotalTerritoryAreaSqm();

    final textTheme = Theme.of(context).textTheme;

    // Convert zones to FlutterMap Polygons
    final polygons = zones.map((zone) {
      return Polygon(
        points: zone.points.map((p) => LatLng(p.latitude, p.longitude)).toList(),
        color: Color(zone.color).withAlpha(60),
        borderColor: Color(zone.color),
        borderStrokeWidth: 2.0,
        isFilled: true,
      );
    }).toList();

    final settings = Provider.of<SettingsProvider>(context);
    String tileUrl;
    List<String> subdomains = const [];

    switch (settings.mapStyle) {
      case MapStyle.satellite:
        tileUrl = 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';
        break;
      case MapStyle.classic:
        tileUrl = 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png';
        subdomains = const ['a', 'b', 'c'];
        break;
      case MapStyle.dark:
        tileUrl = 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png';
        subdomains = const ['a', 'b', 'c', 'd'];
        break;
    }

    return Scaffold(
      body: Stack(
        children: [
          // ── Full-screen Map ──────────────────────────────────────────────────
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _mapCenter,
              initialZoom: _zoom,
              minZoom: 6.0,
              maxZoom: 18.0,
              cameraConstraint: CameraConstraint.containCenter(
                bounds: LatLngBounds(
                  const LatLng(35.2, -9.6), // Suroeste (Península / Tarifa)
                  const LatLng(43.8, 4.5),  // Noreste (Península y Baleares)
                ),
              ),
              onPositionChanged: (position, hasGesture) {
                if (hasGesture) {
                  _mapCenter = position.center;
                  _zoom = position.zoom;
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: tileUrl,
                subdomains: subdomains,
                userAgentPackageName: 'com.example.territorio_app',
              ),
              if (polygons.isNotEmpty)
                PolygonLayer(polygons: polygons),
            ],
          ),

          // ── Map Controls (Floating Top Right) ───────────────────────────────
          Positioned(
            top: 56,
            right: 16,
            child: Column(
              children: [
                _MapFloatingButton(
                  icon: Icons.add_rounded,
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    setState(() {
                      _zoom = (_zoom + 1).clamp(3.0, 18.0);
                      _mapController.move(_mapCenter, _zoom);
                    });
                  },
                ),
                const SizedBox(height: 8),
                _MapFloatingButton(
                  icon: Icons.remove_rounded,
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    setState(() {
                      _zoom = (_zoom - 1).clamp(3.0, 18.0);
                      _mapController.move(_mapCenter, _zoom);
                    });
                  },
                ),
                const SizedBox(height: 8),
                _MapFloatingButton(
                  icon: _isLoadingLocation ? Icons.hourglass_empty_rounded : Icons.my_location_rounded,
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    _centerOnCurrentLocation();
                  },
                ),
              ],
            ),
          ),

          // ── Bottom Territory Stats Panel ───────────────────────────────────
          Positioned(
            bottom: 110, // Avoid overlapping the transparent bottom navigation
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: TerritorioColors.surface.withAlpha(225),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: TerritorioColors.divider.withAlpha(100),
                  width: 0.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(150),
                    blurRadius: 15.0,
                    spreadRadius: 2.0,
                    offset: const Offset(0, 5),
                  )
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: TerritorioColors.primary.withAlpha(30),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.map_rounded,
                      color: TerritorioColors.primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          Texts.get(context, 'claimed_territory'),
                          style: textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: TerritorioColors.textSecondary,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          Formatters.formatArea(totalAreaSqm),
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: TerritorioColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: TerritorioColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: TerritorioColors.divider),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${zones.length}',
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: TerritorioColors.primary,
                          ),
                        ),
                        Text(
                          Texts.get(context, 'zones'),
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: TerritorioColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapFloatingButton extends StatelessWidget {
  const _MapFloatingButton({
    required this.icon,
    required this.onPressed,
  });

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: TerritorioColors.surface.withAlpha(230),
        shape: BoxShape.circle,
        border: Border.all(color: TerritorioColors.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(100),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IconButton(
        icon: Icon(icon, size: 20),
        color: TerritorioColors.textPrimary,
        onPressed: onPressed,
        padding: EdgeInsets.zero,
      ),
    );
  }
}
