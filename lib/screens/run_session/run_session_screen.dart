import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../app/theme.dart';
import '../../core/services/achievement_service.dart';
import '../../core/services/location_service.dart';
import '../../core/services/run_tracker_service.dart';
import '../../core/services/territory_service.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/texts.dart';
import '../../widgets/mini_map_preview.dart';
import '../../widgets/run_metric_tile.dart';

class RunSessionScreen extends StatefulWidget {
  const RunSessionScreen({super.key});

  @override
  State<RunSessionScreen> createState() => _RunSessionScreenState();
}

class _RunSessionScreenState extends State<RunSessionScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _stopHoldController;
  bool _isHoldingStop = false;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable(); // Keep screen on during run

    _stopHoldController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _completeRun();
        }
      });
  }

  @override
  void dispose() {
    WakelockPlus.disable(); // Release wakelock
    _stopHoldController.dispose();
    super.dispose();
  }

  Future<void> _completeRun() async {
    HapticFeedback.heavyImpact();
    final tracker = Provider.of<RunTrackerService>(context, listen: false);
    final territoryService = Provider.of<TerritoryService>(context, listen: false);
    final achievementService = Provider.of<AchievementService>(context, listen: false);

    // Calculate conquered area for this run session
    double territoryGainedSqm = 0.0;
    if (tracker.routePoints.isNotEmpty) {
      try {
        final newZone = await territoryService.conquerNewZone(
          runSessionId: tracker.currentSessionId!,
          routePoints: tracker.routePoints,
        );
        territoryGainedSqm = newZone.areaSqm;
      } catch (e) {
        debugPrint('Territory calculation failed: $e');
      }
    }

    // Stop and save
    final session = await tracker.stopRun(territoryGainedSqm: territoryGainedSqm);

    // Verify and unlock achievements based on this run
    final newlyUnlocked = await achievementService.verifyAchievementsAfterRun(session);

    if (newlyUnlocked.isNotEmpty) {
      // Trigger a special haptic pattern for achievements
      HapticFeedback.vibrate();
      await Future.delayed(const Duration(milliseconds: 150));
      HapticFeedback.vibrate();
    }

    if (mounted) {
      context.go('/run/summary');
    }
  }

  void _onStopHoldStart(TapDownDetails details) {
    setState(() => _isHoldingStop = true);
    _stopHoldController.forward();
    HapticFeedback.lightImpact();
  }

  void _onStopHoldEnd() {
    setState(() => _isHoldingStop = false);
    if (_stopHoldController.status != AnimationStatus.completed) {
      _stopHoldController.reverse();
    }
  }

  void _showDiscardDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: TerritorioColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          Texts.get(context, 'discard_run_title'),
          style: const TextStyle(color: TerritorioColors.textPrimary, fontWeight: FontWeight.bold),
        ),
        content: Text(
          Texts.get(context, 'discard_run_message'),
          style: const TextStyle(color: TerritorioColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(Texts.get(context, 'resume'), style: const TextStyle(color: TerritorioColors.primary)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              final tracker = Provider.of<RunTrackerService>(context, listen: false);
              tracker.discardRun();
              context.go('/home');
            },
            child: Text(Texts.get(context, 'discard'), style: const TextStyle(color: TerritorioColors.error)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tracker = Provider.of<RunTrackerService>(context);
    final locationService = Provider.of<LocationService>(context, listen: false);
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      canPop: false, // Prevent accidental back button
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _showDiscardDialog();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              // ── Map Preview ──────────────────────────────────────────────────
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Stack(
                    children: [
                      MiniMapPreview(
                        routePoints: tracker.routePoints,
                        followPoint: tracker.currentPoint,
                        followHeading: tracker.heading,
                        followAccuracy: tracker.currentPosition?.accuracy,
                        height: double.infinity,
                      ),
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha(200),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: TerritorioColors.primary.withAlpha(80),
                              width: 0.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: TerritorioColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                tracker.state == RunState.running
                                    ? (locationService.isDemoTracking ? 'DEMO ZARAGOZA' : 'GPS LIVE')
                                    : Texts.get(context, 'paused').toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: TerritorioColors.textPrimary,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Elapsed Time ─────────────────────────────────────────────────
              Expanded(
                flex: 3,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        Formatters.formatDuration(tracker.elapsedTime),
                        style: textTheme.displayLarge?.copyWith(
                          fontSize: 72,
                          fontWeight: FontWeight.w900,
                          color: tracker.state == RunState.paused
                              ? TerritorioColors.textDisabled
                              : TerritorioColors.textPrimary,
                          letterSpacing: -1.0,
                        ),
                      ),
                      Text(
                        Texts.get(context, 'duration').toUpperCase(),
                        style: textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: TerritorioColors.textSecondary,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Live Metrics Grid ────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    RunMetricTile(
                      value: Formatters.formatDistance(tracker.distanceMeters),
                      label: Texts.get(context, 'distance'),
                    ),
                    RunMetricTile(
                      value: Formatters.formatPace(tracker.currentPaceMinKm),
                      label: Texts.get(context, 'pace'),
                      valueColor: tracker.currentPaceMinKm > 0 && tracker.currentPaceMinKm < 5.0
                          ? TerritorioColors.success
                          : tracker.currentPaceMinKm > 6.5
                              ? TerritorioColors.warning
                              : TerritorioColors.textPrimary,
                    ),
                    RunMetricTile(
                      value: Formatters.formatCalories(tracker.caloriesBurned),
                      label: Texts.get(context, 'calories'),
                    ),
                  ],
                ),
              ),

              // ── Controls Panel ───────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.all(32.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Pause / Resume Button
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        if (tracker.state == RunState.running) {
                          tracker.pauseRun();
                        } else {
                          tracker.resumeRun();
                        }
                      },
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tracker.state == RunState.running
                              ? TerritorioColors.surfaceVariant
                              : TerritorioColors.primary.withAlpha(200),
                          border: Border.all(
                            color: tracker.state == RunState.running
                                ? TerritorioColors.divider
                                : TerritorioColors.primary,
                          ),
                        ),
                        child: Icon(
                          tracker.state == RunState.running
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 36,
                          color: tracker.state == RunState.running
                              ? TerritorioColors.textPrimary
                              : TerritorioColors.background,
                        ),
                      ),
                    ),

                    // Hold to Stop Button
                    GestureDetector(
                      onTapDown: _onStopHoldStart,
                      onTapUp: (_) => _onStopHoldEnd(),
                      onTapCancel: _onStopHoldEnd,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Glow border representing progress
                          SizedBox(
                            width: 78,
                            height: 78,
                            child: CircularProgressIndicator(
                              value: _stopHoldController.value,
                              backgroundColor: Colors.transparent,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                TerritorioColors.error,
                              ),
                              strokeWidth: 4.0,
                            ),
                          ),
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _isHoldingStop
                                  ? TerritorioColors.error
                                  : TerritorioColors.surfaceVariant,
                              border: Border.all(
                                color: _isHoldingStop
                                    ? TerritorioColors.error
                                    : TerritorioColors.divider,
                              ),
                            ),
                            child: Icon(
                              Icons.stop_rounded,
                              size: 36,
                              color: _isHoldingStop
                                  ? TerritorioColors.background
                                  : TerritorioColors.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Hold-to-stop instruction text
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  Texts.get(context, 'hold_to_stop'),
                  style: TextStyle(
                    fontSize: 12,
                    color: TerritorioColors.textDisabled,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
