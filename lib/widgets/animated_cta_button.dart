import 'package:flutter/material.dart';

import '../app/theme.dart';

/// ──────────────────────────────────────────────────────────────────────────────
/// AnimatedCtaButton – Reusable primary call‑to‑action with micro‑interactions
/// ──────────────────────────────────────────────────────────────────────────────
/// Design decisions:
///   • Scale‑down on press (0.96) gives tactile feel without being jarring.
///   • Subtle green glow behind the button via a blurred [BoxShadow] that
///     intensifies on hover / press – adds depth on the dark canvas.
///   • All animation driven by a single [AnimationController] for performance.
/// ──────────────────────────────────────────────────────────────────────────────

class AnimatedCtaButton extends StatefulWidget {
  const AnimatedCtaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  State<AnimatedCtaButton> createState() => _AnimatedCtaButtonState();
}

class _AnimatedCtaButtonState extends State<AnimatedCtaButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;

  // Track pressed state for glow intensity.
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
      reverseDuration: const Duration(milliseconds: 200),
    );
    // Slight scale‑down: 1.0 → 0.96.
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails _) {
    _controller.forward();
    setState(() => _isPressed = true);
  }

  void _handleTapUp(TapUpDetails _) {
    _controller.reverse();
    setState(() => _isPressed = false);
  }

  void _handleTapCancel() {
    _controller.reverse();
    setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      onTap: widget.onPressed,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: _buildButtonContent(context),
      ),
    );
  }

  Widget _buildButtonContent(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 18),
      decoration: BoxDecoration(
        // Gradient fill for a richer look than flat color.
        gradient: const LinearGradient(
          colors: [TerritorioColors.primary, TerritorioColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          // Ambient glow – intensifies when pressed.
          BoxShadow(
            color: _isPressed
                ? TerritorioColors.primary.withAlpha(100)
                : TerritorioColors.primary.withAlpha(50),
            blurRadius: _isPressed ? 28 : 16,
            spreadRadius: _isPressed ? 2 : 0,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.icon != null) ...[
            Icon(widget.icon, size: 22, color: TerritorioColors.background),
            const SizedBox(width: 12),
          ],
          Text(
            widget.label,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ],
      ),
    );
  }
}
