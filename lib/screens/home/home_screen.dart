import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../widgets/animated_cta_button.dart';

/// ──────────────────────────────────────────────────────────────────────────────
/// HomeScreen – Landing / hero screen of Territorio
/// ──────────────────────────────────────────────────────────────────────────────
/// Layout structure (top → bottom, vertically centered):
///   1. Brand mark  – app name in bold display type
///   2. Tagline     – single‑line motivational copy in muted gray
///   3. CTA button  – "Start Running" with glow + press animation
///
/// Entrance animation:
///   • Staggered fade + upward slide using an [AnimationController].
///   • Each element has a slightly delayed interval so they cascade in,
///     giving the screen a polished "reveal" feel on first load.
/// ──────────────────────────────────────────────────────────────────────────────

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;

  // Staggered intervals for the three content blocks.
  late final Animation<double> _brandOpacity;
  late final Animation<Offset> _brandSlide;

  late final Animation<double> _taglineOpacity;
  late final Animation<Offset> _taglineSlide;

  late final Animation<double> _ctaOpacity;
  late final Animation<Offset> _ctaSlide;

  @override
  void initState() {
    super.initState();

    // Total entrance duration: 1200 ms – feels snappy but visible.
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    // ── Brand mark: 0 % → 50 % ───────────────────────────────────────────
    _brandOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );
    _brandSlide = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOutCubic),
      ),
    );

    // ── Tagline: 20 % → 65 % ─────────────────────────────────────────────
    _taglineOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.2, 0.65, curve: Curves.easeOut),
      ),
    );
    _taglineSlide = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.2, 0.65, curve: Curves.easeOutCubic),
      ),
    );

    // ── CTA button: 40 % → 100 % ─────────────────────────────────────────
    _ctaOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.4, 1.0, curve: Curves.easeOut),
      ),
    );
    _ctaSlide = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.4, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    // Fire the entrance animation on first frame.
    _entranceController.forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  // ── Event handlers ──────────────────────────────────────────────────────

  void _onStartRunning() {
    // TODO: Navigate to the run‑session screen once implemented.
    debugPrint('Start Running tapped – ready for navigation.');
  }

  // ── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Brand mark ────────────────────────────────────────────
                _FadeSlideTransition(
                  opacity: _brandOpacity,
                  slide: _brandSlide,
                  child: Text(
                    'Territorio',
                    style: textTheme.displayLarge?.copyWith(
                      // Accent the brand name with the primary green for impact.
                      color: TerritorioColors.primary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

                const SizedBox(height: 16),

                // ── Tagline ───────────────────────────────────────────────
                _FadeSlideTransition(
                  opacity: _taglineOpacity,
                  slide: _taglineSlide,
                  child: Text(
                    'Run. Conquer. Own your territory.',
                    style: textTheme.bodyLarge?.copyWith(
                      color: TerritorioColors.textSecondary,
                      letterSpacing: 0.8,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

                const SizedBox(height: 56),

                // ── CTA ───────────────────────────────────────────────────
                _FadeSlideTransition(
                  opacity: _ctaOpacity,
                  slide: _ctaSlide,
                  child: AnimatedCtaButton(
                    label: 'Start Running',
                    icon: Icons.directions_run_rounded,
                    onPressed: _onStartRunning,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ──────────────────────────────────────────────────────────────────────────────
/// _FadeSlideTransition – Combines opacity + fractional slide in one widget.
/// ──────────────────────────────────────────────────────────────────────────────
/// Extracted to keep the build tree readable. Accepts pre‑built [Animation]
/// objects so it stays stateless and cheap to rebuild.

class _FadeSlideTransition extends StatelessWidget {
  const _FadeSlideTransition({
    required this.opacity,
    required this.slide,
    required this.child,
  });

  final Animation<double> opacity;
  final Animation<Offset> slide;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: slide,
      child: FadeTransition(
        opacity: opacity,
        child: child,
      ),
    );
  }
}
