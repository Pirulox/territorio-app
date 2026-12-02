import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../app/theme.dart';

/// Animates the displayed user position (and heading) from one GPS fix to the
/// next, so the marker glides along the street like in Google Maps instead of
/// jumping once per second.
class SmoothLocationAnimator {
  SmoothLocationAnimator({
    required TickerProvider vsync,
    required this.onTick,
    Duration duration = const Duration(milliseconds: 1000),
  }) : _controller = AnimationController(vsync: vsync, duration: duration) {
    _controller.addListener(_tick);
  }

  final AnimationController _controller;

  /// Called on every animation frame with the interpolated position.
  final void Function(LatLng position, double? heading) onTick;

  LatLng? _from;
  LatLng? _to;
  double? _fromHeading;
  double? _toHeading;

  LatLng? position;
  double? heading;

  void update(LatLng target, {double? heading}) {
    final current = position;
    // First fix, or a big jump (e.g. GPS reacquired): snap instead of gliding.
    if (current == null ||
        const Distance().as(LengthUnit.Meter, current, target) > 200) {
      _controller.stop();
      position = target;
      this.heading = heading ?? this.heading;
      _from = _to = target;
      _fromHeading = _toHeading = this.heading;
      onTick(target, this.heading);
      return;
    }
    _from = current;
    _to = target;
    _fromHeading = this.heading;
    _toHeading = heading ?? this.heading;
    _controller.forward(from: 0);
  }

  void _tick() {
    final from = _from, to = _to;
    if (from == null || to == null) return;
    final t = _controller.value;
    position = LatLng(
      from.latitude + (to.latitude - from.latitude) * t,
      from.longitude + (to.longitude - from.longitude) * t,
    );
    heading = _lerpAngle(_fromHeading, _toHeading, t);
    onTick(position!, heading);
  }

  /// Interpolates along the shortest arc (e.g. 350° → 10° goes through 0°).
  static double? _lerpAngle(double? a, double? b, double t) {
    if (b == null) return a;
    if (a == null) return b;
    final delta = ((b - a + 540) % 360) - 180;
    return (a + delta * t + 360) % 360;
  }

  void reset() {
    _controller.stop();
    position = null;
    heading = null;
    _from = _to = null;
  }

  void dispose() => _controller.dispose();
}

/// Size of the marker box, to use as the [Marker] width/height.
const double userLocationMarkerSize = 56;

/// Builds the user-location marker for a [MarkerLayer].
Marker buildUserLocationMarker(LatLng position, {double? heading}) => Marker(
      point: position,
      width: userLocationMarkerSize,
      height: userLocationMarkerSize,
      child: UserLocationMarker(heading: heading),
    );

/// Accuracy halo (radius in metres) to draw under the marker.
CircleMarker buildAccuracyCircle(LatLng position, double accuracyMeters) => CircleMarker(
      point: position,
      radius: accuracyMeters,
      useRadiusInMeter: true,
      color: TerritorioColors.primary.withAlpha(35),
      borderColor: TerritorioColors.primary.withAlpha(90),
      borderStrokeWidth: 1,
    );

/// Navigation arrow pointing in the direction of travel. Without a known
/// heading it shows a pulsing dot instead.
class UserLocationMarker extends StatefulWidget {
  const UserLocationMarker({super.key, this.heading});

  /// Degrees clockwise from north, or null if unknown.
  final double? heading;

  @override
  State<UserLocationMarker> createState() => _UserLocationMarkerState();
}

class _UserLocationMarkerState extends State<UserLocationMarker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final heading = widget.heading;
    return Stack(
      alignment: Alignment.center,
      children: [
        AnimatedBuilder(
          animation: _pulse,
          builder: (context, _) => Container(
            width: 24 + 30 * _pulse.value,
            height: 24 + 30 * _pulse.value,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: TerritorioColors.primary
                  .withAlpha(((1 - _pulse.value) * 90).round()),
            ),
          ),
        ),
        if (heading == null)
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: TerritorioColors.primary,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 6)],
            ),
          )
        else
          Transform.rotate(
            angle: heading * math.pi / 180,
            child: const SizedBox(
              width: 36,
              height: 36,
              child: CustomPaint(painter: _ArrowPainter()),
            ),
          ),
      ],
    );
  }
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(w / 2, 0)
      ..lineTo(w * 0.92, h * 0.92)
      ..lineTo(w / 2, h * 0.70)
      ..lineTo(w * 0.08, h * 0.92)
      ..close();

    canvas.drawShadow(path, Colors.black, 3, false);
    canvas.drawPath(path, Paint()..color = TerritorioColors.primary);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
