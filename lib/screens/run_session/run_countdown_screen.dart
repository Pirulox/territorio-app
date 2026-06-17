import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/services/run_tracker_service.dart';

class RunCountdownScreen extends StatefulWidget {
  const RunCountdownScreen({super.key});

  @override
  State<RunCountdownScreen> createState() => _RunCountdownScreenState();
}

class _RunCountdownScreenState extends State<RunCountdownScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _opacityAnimation;
  int _currentStep = 0;

  static const _steps = ['3', '2', '1', 'GO!'];
  static const _stepColors = [
    TerritorioColors.textSecondary,
    TerritorioColors.textSecondary,
    TerritorioColors.primary,
    TerritorioColors.primary,
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _scaleAnimation = Tween<double>(begin: 0.3, end: 1.3).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.elasticOut,
      ),
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.4, curve: Curves.easeOut),
      ),
    );

    _startCountdown();
  }

  Future<void> _startCountdown() async {
    for (int i = 0; i < _steps.length; i++) {
      if (!mounted) return;
      setState(() => _currentStep = i);
      HapticFeedback.mediumImpact(); // Play physical vibration
      _controller.forward(from: 0.0);
      await Future.delayed(const Duration(milliseconds: 900));
    }

    if (!mounted) return;

    try {
      final tracker = Provider.of<RunTrackerService>(context, listen: false);
      await tracker.startRun();
      if (mounted) {
        context.go('/run/session');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error initializing GPS: $e'),
            backgroundColor: TerritorioColors.error,
          ),
        );
        context.go('/home');
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TerritorioColors.background,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Opacity(
              opacity: _opacityAnimation.value,
              child: Transform.scale(
                scale: _scaleAnimation.value,
                child: Text(
                  _steps[_currentStep],
                  style: TextStyle(
                    fontSize: _currentStep == 3 ? 90 : 130,
                    fontWeight: FontWeight.w900,
                    color: _stepColors[_currentStep],
                    letterSpacing: -2,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
