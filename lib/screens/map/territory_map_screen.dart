import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/services/location_service.dart';
import '../../core/services/territory_service.dart';
import '../../core/services/settings_provider.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/texts.dart';
import '../../widgets/user_location_marker.dart';

class TerritoryMapScreen extends StatefulWidget {
  const TerritoryMapScreen({super.key});

  @override
  State<TerritoryMapScreen> createState() => _TerritoryMapScreenState();
}

class _TerritoryMapScreenState extends State<TerritoryMapScreen>
    with TickerProviderStateMixin {
  final MapController _mapController = MapController();
  LatLng _mapCenter = const LatLng(41.6488, -0.8891); // Default Zaragoza
  double _zoom = 13.0;
  bool _isLoadingLocation = false;
  bool _followUser = true;
  bool _isDemoMode = false;
  bool _demoBlockCompleted = false;
  LatLng? _currentUserPosition;
  double? _locationAccuracy;
  String? _locationError;
  double? _heading;
  LocationSample? _lastFix;
  bool _mapReady = false;
  late final SmoothLocationAnimator _animator;
  StreamSubscription<LocationSample>? _positionSubscription;
  Timer? _demoTimer;
  int _demoPointIndex = 0;
  final List<LatLng> _demoTrail = [];

  // Panel entrance animation
  late final AnimationController _panelController;
  late final Animation<Offset> _panelSlide;
  late final AnimationController _demoCompletionController;

  static const _zaragozaDemoRoute = <LatLng>[
    LatLng(41.65658, -0.88143),
    LatLng(41.65703, -0.88031),
    LatLng(41.65629, -0.87946),
    LatLng(41.65578, -0.88054),
    LatLng(41.65658, -0.88143),
  ];

  @override
  void initState() {
    super.initState();
    _panelController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _panelSlide = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _panelController,
      curve: Curves.easeOutCubic,
    ));
    _demoCompletionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..addListener(() {
        if (mounted) setState(() {});
      });

    _animator = SmoothLocationAnimator(
      vsync: this,
      onTick: (position, heading) {
        if (!mounted) return;
        setState(() => _currentUserPosition = position);
        if (_followUser && _mapReady) {
          _mapCenter = position;
          _mapController.move(position, _mapController.camera.zoom);
        }
      },
    );

    _centerOnCurrentLocation();
    _panelController.forward();
  }

  @override
  void dispose() {
    _animator.dispose();
    _positionSubscription?.cancel();
    _demoTimer?.cancel();
    _panelController.dispose();
    _demoCompletionController.dispose();
    super.dispose();
  }

  Future<void> _centerOnCurrentLocation() async {
    // Already tracking: just re-enable follow mode and fly back to the user.
    final known = _animator.position;
    if (known != null && (_positionSubscription != null || _isDemoMode)) {
      setState(() => _followUser = true);
      _zoom = _mapController.camera.zoom < 16 ? 17 : _mapController.camera.zoom;
      _mapController.move(known, _zoom);
      return;
    }

    setState(() {
      _isLoadingLocation = true;
      _locationError = null;
      _followUser = true;
    });
    try {
      final locationService = Provider.of<LocationService>(context, listen: false);
      if (!await locationService.checkPermission()) {
        throw Exception('Location permission not granted or services disabled.');
      }
      // Start the live stream first so the marker appears with the first fix.
      _startWatchingPosition();
      final position = await locationService.getCurrentLocation();
      if (_lastFix == null) {
        _applyFix(LocationSample.fromPosition(position));
      }
      if (_mapReady && _animator.position != null) {
        _mapController.move(_animator.position!, 17);
      }
    } catch (e) {
      debugPrint('Error centering map: $e');
      // The live stream may already be delivering fixes; only report an
      // error if we still have no position at all.
      if (mounted && _lastFix == null) {
        setState(() {
          _isLoadingLocation = false;
          _locationError = 'No se pudo obtener tu ubicación. Revisa el GPS.';
        });
      }
    }
  }

  void _startWatchingPosition() {
    if (_isDemoMode) return;
    _positionSubscription?.cancel();
    final locationService = Provider.of<LocationService>(context, listen: false);
    _positionSubscription = locationService.getLiveStream().listen(
      _applyFix,
      onError: (_) {
        if (mounted) setState(() => _locationError = 'Se perdió la señal GPS.');
      },
    );
  }

  /// Moves the marker to a new fix. Imprecise fixes still move the marker
  /// (with a wide accuracy halo) so it never freezes, like Google Maps.
  void _applyFix(LocationSample fix) {
    if (!mounted) return;
    final previous = _lastFix;
    if (fix.heading != null) {
      _heading = fix.heading;
    } else if (previous != null &&
        Geolocator.distanceBetween(previous.latitude, previous.longitude,
                fix.latitude, fix.longitude) >
            3) {
      _heading = Geolocator.bearingBetween(
          previous.latitude, previous.longitude, fix.latitude, fix.longitude);
    }
    _lastFix = fix;

    final isFirstFix = _animator.position == null;
    final precise = fix.accuracy > 0 && fix.accuracy <= LocationService.maxUsableAccuracyMeters;
    setState(() {
      _locationAccuracy = fix.accuracy;
      _isLoadingLocation = false;
      _locationError = precise ? null : 'Señal GPS imprecisa (±${fix.accuracy.round()} m)';
    });
    _animator.update(LatLng(fix.latitude, fix.longitude), heading: _heading);
    if (isFirstFix && _followUser && _mapReady) {
      _zoom = 17;
      _mapController.move(_animator.position!, _zoom);
    }
  }

  void _toggleDemoMode() {
    if (_isDemoMode) {
      _demoTimer?.cancel();
      Provider.of<LocationService>(context, listen: false).stopDemoTracking();
      _animator.reset();
      _lastFix = null;
      _heading = null;
      setState(() {
        _isDemoMode = false;
        _currentUserPosition = null;
        _demoTrail.clear();
        _demoBlockCompleted = false;
        _demoCompletionController.reset();
      });
      _centerOnCurrentLocation();
      return;
    }

    _positionSubscription?.cancel();
    _positionSubscription = null;
    _animator.reset();
    _lastFix = null;
    _heading = null;
    Provider.of<LocationService>(context, listen: false).startDemoTracking();
    setState(() {
      _isDemoMode = true;
      _followUser = true;
      _demoPointIndex = 0;
      _demoTrail.clear();
      _demoBlockCompleted = false;
      _locationError = null;
      _locationAccuracy = 5;
      _demoCompletionController.reset();
    });
    _advanceDemoRoute();
    _demoTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _advanceDemoRoute();
    });
  }

  void _advanceDemoRoute() {
    if (!mounted || !_isDemoMode) return;
    final point = _zaragozaDemoRoute[_demoPointIndex];
    // Face the direction of travel: from the previous point to this one.
    final from = _demoPointIndex > 0 ? _zaragozaDemoRoute[_demoPointIndex - 1] : point;
    final to = _demoPointIndex > 0 ? point : _zaragozaDemoRoute[1];
    final isFirst = _animator.position == null;
    setState(() => _demoTrail.add(point));
    _animator.update(
      point,
      heading: Geolocator.bearingBetween(from.latitude, from.longitude, to.latitude, to.longitude),
    );
    if (isFirst && _mapReady) _mapController.move(point, 17);

    _demoPointIndex += 1;
    if (_demoPointIndex == _zaragozaDemoRoute.length) {
      _demoTimer?.cancel();
      setState(() => _demoBlockCompleted = true);
      _demoCompletionController.forward(from: 0);
    }
  }

  void _cycleMapStyle() {
    final settings = Provider.of<SettingsProvider>(context, listen: false);
    HapticFeedback.lightImpact();
    switch (settings.mapStyle) {
      case MapStyle.dark:
        settings.setMapStyle(MapStyle.satellite);
        break;
      case MapStyle.satellite:
        settings.setMapStyle(MapStyle.classic);
        break;
      case MapStyle.classic:
        settings.setMapStyle(MapStyle.dark);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final territoryService = Provider.of<TerritoryService>(context);
    final zones = territoryService.getConqueredZones();
    final totalAreaSqm = territoryService.getTotalTerritoryAreaSqm();

    final textTheme = Theme.of(context).textTheme;

    // Convert zones to FlutterMap Polygons with temporal differentiation
    final now = DateTime.now();
    final polygons = zones.map((zone) {
      // Newer zones are brighter, older zones more muted
      final ageHours = now.difference(zone.conqueredAt).inHours;
      final alphaFill = ageHours < 24 ? 90 : (ageHours < 168 ? 70 : 50);
      final alphaBorder = ageHours < 24 ? 220 : (ageHours < 168 ? 180 : 140);

      return Polygon(
        points: zone.points.map((p) => LatLng(p.latitude, p.longitude)).toList(),
        color: Color(zone.color).withAlpha(alphaFill),
        borderColor: Color(zone.color).withAlpha(alphaBorder),
        borderStrokeWidth: ageHours < 24 ? 2.5 : 2.0,
      );
    }).toList();
    if (_demoBlockCompleted) {
      polygons.add(
        Polygon(
          points: _zaragozaDemoRoute,
          color: TerritorioColors.primary.withAlpha(
            (45 + (_demoCompletionController.value * 115)).round(),
          ),
          borderColor: TerritorioColors.primary,
          borderStrokeWidth: 3,
        ),
      );
    }

    final settings = Provider.of<SettingsProvider>(context);
    // Free, key-less tile providers (CARTO basemaps now require an API key).
    String tileUrl;
    int maxNativeZoom = 19;
    String attribution;

    switch (settings.mapStyle) {
      case MapStyle.satellite:
        tileUrl = 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';
        attribution = 'Tiles © Esri';
        break;
      case MapStyle.classic:
        tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
        attribution = '© OpenStreetMap contributors';
        break;
      case MapStyle.dark:
        tileUrl = 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}';
        // This service has no data past z16; flutter_map upscales beyond it.
        maxNativeZoom = 16;
        attribution = 'Tiles © Esri — Esri, HERE, Garmin, © OpenStreetMap contributors';
        break;
    }

    // Build user location marker
    final List<Marker> markers = [];
    final userPosition = _currentUserPosition;
    if (userPosition != null) {
      markers.add(buildUserLocationMarker(userPosition, heading: _animator.heading));
    }
    // The trail ends at the (animated) marker so it never runs ahead of it.
    final demoTrail = _demoTrail.isEmpty || userPosition == null
        ? _demoTrail
        : [..._demoTrail.sublist(0, _demoTrail.length - 1), userPosition];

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
              onMapReady: () {
                _mapReady = true;
                final position = _animator.position;
                if (position != null && _followUser) _mapController.move(position, 17);
              },
              onPositionChanged: (position, hasGesture) {
                if (hasGesture) {
                  _mapCenter = position.center;
                  _zoom = position.zoom;
                  _followUser = false;
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: tileUrl,
                maxNativeZoom: maxNativeZoom,
                userAgentPackageName: 'com.example.territorio_app',
              ),
              SimpleAttributionWidget(
                source: Text(attribution, style: const TextStyle(fontSize: 10)),
                backgroundColor: Colors.white.withAlpha(180),
                alignment: Alignment.bottomLeft,
              ),
              if (polygons.isNotEmpty)
                PolygonLayer(polygons: polygons),
              if (demoTrail.length > 1)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: demoTrail,
                      color: TerritorioColors.primary,
                      strokeWidth: 5,
                    ),
                  ],
                ),
              if (userPosition != null && !_isDemoMode && _locationAccuracy != null)
                CircleLayer(
                  circles: [buildAccuracyCircle(userPosition, _locationAccuracy!)],
                ),
              if (markers.isNotEmpty)
                MarkerLayer(markers: markers),
            ],
          ),

          Positioned(
            top: 56,
            left: 16,
            child: _LocationStatus(
              isLoading: _isLoadingLocation,
              accuracy: _locationAccuracy,
              error: _locationError,
              isFollowing: _followUser,
              isDemoMode: _isDemoMode,
            ),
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
                    final camera = _mapController.camera;
                    _zoom = (camera.zoom + 1).clamp(3.0, 18.0);
                    _mapController.move(camera.center, _zoom);
                  },
                ),
                const SizedBox(height: 8),
                _MapFloatingButton(
                  icon: Icons.remove_rounded,
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    final camera = _mapController.camera;
                    _zoom = (camera.zoom - 1).clamp(3.0, 18.0);
                    _mapController.move(camera.center, _zoom);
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
                const SizedBox(height: 8),
                _MapFloatingButton(
                  icon: _isDemoMode ? Icons.stop_circle_rounded : Icons.play_circle_fill_rounded,
                  onPressed: _toggleDemoMode,
                ),
                const SizedBox(height: 8),
                // Map style toggle button
                _MapFloatingButton(
                  icon: Icons.layers_rounded,
                  onPressed: _cycleMapStyle,
                ),
              ],
            ),
          ),

          // ── Bottom Territory Stats Panel (animated) ─────────────────────────
          Positioned(
            bottom: 110, // Avoid overlapping the transparent bottom navigation
            left: 16,
            right: 16,
            child: SlideTransition(
              position: _panelSlide,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: TerritorioColors.surface.withAlpha(225),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: TerritorioColors.primary.withAlpha(40),
                    width: 0.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(150),
                      blurRadius: 15.0,
                      spreadRadius: 2.0,
                      offset: const Offset(0, 5),
                    ),
                    BoxShadow(
                      color: TerritorioColors.primary.withAlpha(15),
                      blurRadius: 20.0,
                      spreadRadius: 1.0,
                    ),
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
          ),
        ],
      ),
    );
  }
}

/// GPS status pill shown at the top-left of the map.
class _LocationStatus extends StatelessWidget {
  const _LocationStatus({
    required this.isLoading,
    required this.accuracy,
    required this.error,
    required this.isFollowing,
    required this.isDemoMode,
  });

  final bool isLoading;
  final double? accuracy;
  final String? error;
  final bool isFollowing;
  final bool isDemoMode;

  @override
  Widget build(BuildContext context) {
    final hasError = error != null;
    final label = isDemoMode ? 'DEMO ZARAGOZA · RECORRIDO SIMULADO' : isLoading
        ? 'BUSCANDO GPS'
        : hasError
            ? error!
            : 'GPS ${accuracy!.round()} m${isFollowing ? ' · SIGUIENDO' : ''}';
    final color = hasError ? TerritorioColors.warning : TerritorioColors.primary;

    return Container(
      constraints: const BoxConstraints(maxWidth: 250),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: TerritorioColors.surface.withAlpha(235),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withAlpha(130)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 10,
            height: 10,
            child: isLoading
                ? const CircularProgressIndicator(strokeWidth: 2)
                : DecoratedBox(
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: TerritorioColors.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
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
