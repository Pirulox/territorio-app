import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/services/achievement_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/settings_provider.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/texts.dart';
import '../../widgets/achievement_badge.dart';
import '../../widgets/mini_map_preview.dart';

class RunSummaryScreen extends StatefulWidget {
  const RunSummaryScreen({super.key});

  @override
  State<RunSummaryScreen> createState() => _RunSummaryScreenState();
}

class _RunSummaryScreenState extends State<RunSummaryScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final List<Animation<double>> _fadeAnimations;
  late final List<Animation<Offset>> _slideAnimations;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    // Staggered animations setup (5 items: map, territory banner, metrics title + grid, achievements, save button)
    const itemsCount = 5;
    _fadeAnimations = List.generate(itemsCount, (index) {
      final start = index * 0.15;
      final end = (start + 0.35).clamp(0.0, 1.0);
      return Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _entranceController,
          curve: Interval(start, end, curve: Curves.easeOut),
        ),
      );
    });

    _slideAnimations = List.generate(itemsCount, (index) {
      final start = index * 0.15;
      final end = (start + 0.35).clamp(0.0, 1.0);
      return Tween<Offset>(
        begin: const Offset(0.0, 0.25),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: _entranceController,
          curve: Interval(start, end, curve: Curves.easeOutCubic),
        ),
      );
    });

    _entranceController.forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final storage = Provider.of<StorageService>(context, listen: false);
    final achievementService = Provider.of<AchievementService>(context, listen: false);

    // Get the completed run session (the most recent one)
    final sessions = storage.getAllRunSessions();
    if (sessions.isEmpty) {
      return const Scaffold(
        body: Center(child: Text('No run sessions found.')),
      );
    }
    final session = sessions.first;

    // Retrieve achievements unlocked in the last 15 seconds (unlocked during this session)
    final now = DateTime.now();
    final newlyUnlocked = achievementService
        .getAchievementsWithStatus()
        .where((ach) =>
            ach.isUnlocked &&
            ach.unlockedAt != null &&
            now.difference(ach.unlockedAt!).inSeconds < 15)
        .toList();

    final textTheme = Theme.of(context).textTheme;
    final settings = Provider.of<SettingsProvider>(context);
    final isEs = settings.language == 'es';

    return Scaffold(
      appBar: AppBar(
        title: Text(Texts.get(context, 'summary').toUpperCase()),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Map showing final route
              FadeTransition(
                opacity: _fadeAnimations[0],
                child: SlideTransition(
                  position: _slideAnimations[0],
                  child: MiniMapPreview(
                    routePoints: session.routePoints,
                    height: 220,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 2. Conquered Territory Banner
              if (session.territoryGainedSqm > 0)
                FadeTransition(
                  opacity: _fadeAnimations[1],
                  child: SlideTransition(
                    position: _slideAnimations[1],
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 24),
                      decoration: BoxDecoration(
                        color: TerritorioColors.primary.withAlpha(20),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: TerritorioColors.primary.withAlpha(100),
                          width: 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: TerritorioColors.primary.withAlpha(10),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.explore_rounded,
                            color: TerritorioColors.primary,
                            size: 28,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isEs ? '¡Territorio Conquistado!' : 'Territory Claimed!',
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: TerritorioColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isEs
                                      ? 'Conquistaste ${session.territoryGainedSqm.toStringAsFixed(1)} m² de nuevo territorio.'
                                      : 'You conquered ${session.territoryGainedSqm.toStringAsFixed(1)} m² of new territory.',
                                  style: textTheme.bodyMedium?.copyWith(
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

              // 3. Metrics Grid
              FadeTransition(
                opacity: _fadeAnimations[2],
                child: SlideTransition(
                  position: _slideAnimations[2],
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Texts.get(context, 'weekly_stats'),
                        style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.6,
                        children: [
                          _SummaryMetricCard(
                            label: Texts.get(context, 'distance'),
                            value: Formatters.formatDistance(session.distanceMeters),
                            icon: Icons.directions_run_rounded,
                          ),
                          _SummaryMetricCard(
                            label: Texts.get(context, 'duration'),
                            value: Formatters.formatDuration(session.elapsedTime),
                            icon: Icons.timer_rounded,
                          ),
                          _SummaryMetricCard(
                            label: Texts.get(context, 'pace'),
                            value: Formatters.formatPace(session.avgPaceMinKm),
                            icon: Icons.speed_rounded,
                          ),
                          _SummaryMetricCard(
                            label: Texts.get(context, 'calories'),
                            value: Formatters.formatCalories(session.caloriesBurned),
                            icon: Icons.local_fire_department_rounded,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // 4. Newly Unlocked Achievements
              if (newlyUnlocked.isNotEmpty)
                FadeTransition(
                  opacity: _fadeAnimations[3],
                  child: SlideTransition(
                    position: _slideAnimations[3],
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEs ? '¡Logros Desbloqueados! 🎉' : 'Achievements Unlocked 🎉',
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: TerritorioColors.primary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 120,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: newlyUnlocked.length,
                            itemBuilder: (context, index) {
                              return Padding(
                                padding: const EdgeInsets.only(right: 16.0),
                                child: SizedBox(
                                  width: 90,
                                  child: AchievementBadge(
                                    achievement: newlyUnlocked[index],
                                    size: 60,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),

              // 5. Save / Close Buttons
              FadeTransition(
                opacity: _fadeAnimations[4],
                child: SlideTransition(
                  position: _slideAnimations[4],
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        context.go('/home');
                      },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        isEs ? 'GUARDAR Y CERRAR' : 'SAVE & CLOSE',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryMetricCard extends StatelessWidget {
  const _SummaryMetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      color: TerritorioColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: TerritorioColors.textSecondary),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: textTheme.bodySmall?.copyWith(
                    color: TerritorioColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: TerritorioColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
