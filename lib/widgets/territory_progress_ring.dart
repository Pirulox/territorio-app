import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../app/theme.dart';

class TerritoryProgressRing extends StatefulWidget {
  const TerritoryProgressRing({
    super.key,
    required this.progress, // value from 0.0 to 1.0
    required this.level,
    this.size = 120.0,
  });

  final double progress;
  final int level;
  final double size;

  @override
  State<TerritoryProgressRing> createState() => _TerritoryProgressRingState();
}

class _TerritoryProgressRingState extends State<TerritoryProgressRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(TerritoryProgressRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _ProgressRingPainter(
                  progress: _animation.value * widget.progress,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'LVL',
                    style: TextStyle(
                      fontSize: widget.size * 0.12,
                      fontWeight: FontWeight.w700,
                      color: TerritorioColors.textSecondary,
                      letterSpacing: 1.0,
                    ),
                  ),
                  Text(
                    '${widget.level}',
                    style: TextStyle(
                      fontSize: widget.size * 0.32,
                      fontWeight: FontWeight.w900,
                      color: TerritorioColors.textPrimary,
                      height: 1.0,
                    ),
                  ),
                  Text(
                    '${(widget.progress * 100).toInt()}%',
                    style: TextStyle(
                      fontSize: widget.size * 0.12,
                      fontWeight: FontWeight.w600,
                      color: TerritorioColors.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  _ProgressRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 12.0) / 2; // Subtract stroke width

    // Paint background track
    final trackPaint = Paint()
      ..color = TerritorioColors.surfaceVariant
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.0;

    canvas.drawCircle(center, radius, trackPaint);

    // Paint active progress
    final sweepAngle = 2 * math.pi * progress;
    final progressPaint = Paint()
      ..shader = const SweepGradient(
        colors: [
          TerritorioColors.primaryDark,
          TerritorioColors.primary,
          TerritorioColors.primaryDark,
        ],
        stops: [0.0, 0.5, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 8.0;

    // Outer glow effect
    final glowPaint = Paint()
      ..color = TerritorioColors.primary.withAlpha(80)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 14.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);

    canvas.save();
    // Rotate canvas so start is at the top (-90 degrees)
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-math.pi / 2);
    canvas.translate(-center.dx, -center.dy);

    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        0.0,
        sweepAngle,
        false,
        glowPaint,
      );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        0.0,
        sweepAngle,
        false,
        progressPaint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
