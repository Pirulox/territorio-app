import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/territory_service.dart';
import '../../core/services/settings_provider.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/texts.dart';
import '../../widgets/animated_cta_button.dart';
import '../../widgets/mini_map_preview.dart';
import '../../widgets/stat_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final List<Animation<double>> _fadeAnimations;
  late final List<Animation<Offset>> _slideAnimations;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    // Create staggered animations for 5 elements
    const int numItems = 5;
    _fadeAnimations = List.generate(numItems, (i) {
      final start = i * 0.15;
      final end = (start + 0.4).clamp(0.0, 1.0);
      return Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _entranceController,
          curve: Interval(start, end, curve: Curves.easeOut),
        ),
      );
    });

    _slideAnimations = List.generate(numItems, (i) {
      final start = i * 0.15;
      final end = (start + 0.4).clamp(0.0, 1.0);
      return Tween<Offset>(
        begin: const Offset(0.0, 0.15),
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

  String _getGreeting(BuildContext context) {
    final provider = Provider.of<SettingsProvider>(context, listen: false);
    final isEs = provider.language == 'es';
    final hour = DateTime.now().hour;
    if (hour < 6) return isEs ? 'Buenas noches' : 'Good night';
    if (hour < 12) return isEs ? 'Buenos días' : 'Good morning';
    if (hour < 18) return isEs ? 'Buenas tardes' : 'Good afternoon';
    return isEs ? 'Buenas noches' : 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final storage = Provider.of<StorageService>(context);
    final territoryService = Provider.of<TerritoryService>(context);
    final settings = Provider.of<SettingsProvider>(context);

    final stats = storage.getUserStats();
    final sessions = storage.getAllRunSessions();
    final zones = territoryService.getConqueredZones();

    // Calculate weekly distance
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final weekStart = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);
    final weeklySessions = sessions.where((s) => s.startTime.isAfter(weekStart));
    final double weeklyDistanceMeters = weeklySessions.fold(0.0, (sum, s) => sum + s.distanceMeters);

    final textTheme = Theme.of(context).textTheme;
    final displayName = stats.userName.isEmpty ? 'Runner' : stats.userName;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 1. Greeting & User Info ──────────────────────────────────────
              _AnimatedReveal(
                fade: _fadeAnimations[0],
                slide: _slideAnimations[0],
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_getGreeting(context)},',
                      style: textTheme.bodyLarge?.copyWith(
                        color: TerritorioColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      displayName,
                      style: textTheme.headlineLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── 2. Conquered Territory Map Preview ───────────────────────────
              _AnimatedReveal(
                fade: _fadeAnimations[1],
                slide: _slideAnimations[1],
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          Texts.get(context, 'claimed_territory'),
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: TerritorioColors.textPrimary,
                          ),
                        ),
                        Text(
                          settings.language == 'es'
                              ? '${zones.length} zonas conquistadas'
                              : '${zones.length} zones claimed',
                          style: textTheme.bodySmall?.copyWith(
                            color: TerritorioColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    MiniMapPreview(
                      conqueredZones: zones,
                      height: 180,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── 3. Quick Stats Grid ──────────────────────────────────────────
              _AnimatedReveal(
                fade: _fadeAnimations[2],
                slide: _slideAnimations[2],
                child: Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        label: Texts.get(context, 'weekly_progress').toUpperCase(),
                        value: Formatters.formatDistance(weeklyDistanceMeters),
                        icon: Icons.directions_run_rounded,
                        trendLabel: weeklySessions.isNotEmpty
                            ? (settings.language == 'es'
                                ? '+${weeklySessions.length} carreras'
                                : '+${weeklySessions.length} runs')
                            : (settings.language == 'es'
                                ? 'Sin carreras esta semana'
                                : 'No runs this week'),
                        isPositiveTrend: weeklySessions.isNotEmpty,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        label: Texts.get(context, 'streak').toUpperCase(),
                        value: settings.language == 'es'
                            ? '${stats.currentStreakDays} días'
                            : '${stats.currentStreakDays} days',
                        icon: Icons.local_fire_department_rounded,
                        trendLabel: settings.language == 'es'
                            ? 'Máx: ${stats.longestStreakDays} días'
                            : 'Max: ${stats.longestStreakDays} days',
                        isPositiveTrend: stats.currentStreakDays > 0,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── 4. Latest Session Summary Card ───────────────────────────────
              _AnimatedReveal(
                fade: _fadeAnimations[3],
                slide: _slideAnimations[3],
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Texts.get(context, 'recent_runs'),
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: TerritorioColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    sessions.isEmpty
                        ? _buildWelcomeCard(context, settings.language)
                        : _buildLatestRunCard(context, sessions.first),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // ── 5. Main Action CTA Button ────────────────────────────────────
              _AnimatedReveal(
                fade: _fadeAnimations[4],
                slide: _slideAnimations[4],
                child: Center(
                  child: AnimatedCtaButton(
                    label: Texts.get(context, 'start_run'),
                    icon: Icons.play_arrow_rounded,
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      context.go('/run/countdown');
                    },
                  ),
                ),
              ),
              const SizedBox(height: 110), // Padding below content to clear glass navbar
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeCard(BuildContext context, String lang) {
    final textTheme = Theme.of(context).textTheme;
    final isEs = lang == 'es';
    return Card(
      color: TerritorioColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const Icon(
              Icons.explore_rounded,
              size: 44,
              color: TerritorioColors.primary,
            ),
            const SizedBox(height: 12),
            Text(
              isEs ? '¡Reclama tu primera zona!' : 'Claim your first zone!',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: TerritorioColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              isEs
                  ? 'Correr dibujará rutas en el mapa que conquistarán segmentos de la ciudad como tu propio territorio. ¡Prepárate y pulsa COMENZAR abajo!'
                  : 'Running will draw paths on the map that conquer segments of the city as your own territory. Get ready and tap START below!',
              style: textTheme.bodyMedium?.copyWith(
                color: TerritorioColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLatestRunCard(BuildContext context, dynamic session) {
    final textTheme = Theme.of(context).textTheme;
    final settings = Provider.of<SettingsProvider>(context, listen: false);
    return Card(
      color: TerritorioColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: TerritorioColors.primary.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.directions_run_rounded,
                color: TerritorioColors.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Formatters.formatDistance(session.distanceMeters),
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: TerritorioColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    Formatters.formatRelativeDate(session.startTime, lang: settings.language),
                    style: textTheme.bodySmall?.copyWith(
                      color: TerritorioColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Formatters.formatDuration(session.elapsedTime),
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: TerritorioColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  Formatters.formatPace(session.avgPaceMinKm),
                  style: textTheme.bodySmall?.copyWith(
                    color: TerritorioColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedReveal extends StatelessWidget {
  const _AnimatedReveal({
    required this.fade,
    required this.slide,
    required this.child,
  });

  final Animation<double> fade;
  final Animation<Offset> slide;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: slide,
        child: child,
      ),
    );
  }
}
