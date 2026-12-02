import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/settings_provider.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/texts.dart';
import '../../widgets/animated_counter.dart';
import '../../widgets/mini_map_preview.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  String _selectedFilter = 'All Time';
  final List<String> _filters = ['This Week', 'This Month', 'All Time'];

  @override
  Widget build(BuildContext context) {
    final storage = Provider.of<StorageService>(context);
    final allSessions = storage.getAllRunSessions();

    final textTheme = Theme.of(context).textTheme;

    // Filter sessions
    final now = DateTime.now();
    final filteredSessions = allSessions.where((session) {
      if (_selectedFilter == 'This Week') {
        final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
        return session.startTime.isAfter(DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day));
      } else if (_selectedFilter == 'This Month') {
        return session.startTime.year == now.year && session.startTime.month == now.month;
      }
      return true; // All Time
    }).toList()..sort((a, b) => b.startTime.compareTo(a.startTime));

    // Calculate sum of metrics for selected period
    double totalDistanceMeters = 0;
    Duration totalDuration = Duration.zero;
    double totalCalories = 0;
    double totalTerritorySqm = 0;

    for (final s in filteredSessions) {
      totalDistanceMeters += s.distanceMeters;
      totalDuration += s.elapsedTime;
      totalCalories += s.caloriesBurned;
      totalTerritorySqm += s.territoryGainedSqm;
    }

    final settings = Provider.of<SettingsProvider>(context);

    String getTranslatedFilterName(String filter) {
      final isEs = settings.language == 'es';
      switch (filter) {
        case 'This Week':
          return isEs ? 'Esta Semana' : 'This Week';
        case 'This Month':
          return isEs ? 'Este Mes' : 'This Month';
        case 'All Time':
        default:
          return isEs ? 'Todo el Tiempo' : 'All Time';
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(Texts.get(context, 'stats_title')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedFilter,
                dropdownColor: TerritorioColors.surface,
                icon: const Icon(Icons.filter_list_rounded, color: TerritorioColors.primary),
                items: _filters.map((filter) {
                  return DropdownMenuItem(
                    value: filter,
                    child: Text(
                      getTranslatedFilterName(filter),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: TerritorioColors.textPrimary,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    HapticFeedback.lightImpact();
                    setState(() => _selectedFilter = val);
                  }
                },
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Metric Grid for Selected Period ───────────────────────────────
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.5,
                children: [
                  _PeriodStatCard(
                    label: Texts.get(context, 'distance').toUpperCase(),
                    value: totalDistanceMeters / 1000.0,
                    decimals: 1,
                    suffix: ' km',
                    icon: Icons.directions_run_rounded,
                  ),
                  _PeriodStatCard(
                    label: Texts.get(context, 'area').toUpperCase(),
                    value: totalTerritorySqm,
                    decimals: 0,
                    suffix: ' m²',
                    icon: Icons.explore_rounded,
                  ),
                  _PeriodStatCard(
                    label: Texts.get(context, 'duration').toUpperCase(),
                    value: totalDuration.inMinutes.toDouble(),
                    decimals: 0,
                    suffix: ' min',
                    icon: Icons.timer_rounded,
                  ),
                  _PeriodStatCard(
                    label: Texts.get(context, 'calories').toUpperCase(),
                    value: totalCalories,
                    decimals: 0,
                    suffix: ' kcal',
                    icon: Icons.local_fire_department_rounded,
                  ),
                ],
              ),
            ),

            // ── Run History Header ───────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    Texts.get(context, 'recent_runs'),
                    style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    settings.language == 'es'
                        ? '${filteredSessions.length} sesiones'
                        : '${filteredSessions.length} sessions',
                    style: textTheme.bodySmall?.copyWith(color: TerritorioColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── History List View ────────────────────────────────────────────
            Expanded(
              child: filteredSessions.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.directions_run_rounded, size: 48, color: TerritorioColors.textDisabled),
                          const SizedBox(height: 16),
                          Text(
                            settings.language == 'es'
                                ? 'No hay carreras en este período.'
                                : 'No sessions in this period.',
                            style: textTheme.bodyLarge?.copyWith(color: TerritorioColors.textDisabled),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                      itemCount: filteredSessions.length,
                      itemBuilder: (context, index) {
                        final session = filteredSessions[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: _RunHistoryCard(
                            session: session,
                            onTap: () {
                              HapticFeedback.lightImpact();
                              _showRunDetailDialog(context, session);
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showRunDetailDialog(BuildContext context, dynamic session) {
    showDialog(
      context: context,
      builder: (context) {
        final dialogTextTheme = Theme.of(context).textTheme;
        final settings = Provider.of<SettingsProvider>(context, listen: false);
        return Dialog(
          backgroundColor: TerritorioColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: TerritorioColors.divider),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      Formatters.formatRelativeDate(session.startTime, lang: settings.language),
                      style: dialogTextTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.pop(context),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                MiniMapPreview(
                  routePoints: session.routePoints,
                  height: 180,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _DetailMetricTile(
                      label: Texts.get(context, 'distance'),
                      value: Formatters.formatDistance(session.distanceMeters),
                    ),
                    _DetailMetricTile(
                      label: Texts.get(context, 'duration'),
                      value: Formatters.formatDuration(session.elapsedTime),
                    ),
                    _DetailMetricTile(
                      label: Texts.get(context, 'pace'),
                      value: Formatters.formatPace(session.avgPaceMinKm),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (session.territoryGainedSqm > 0)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: TerritorioColors.primary.withAlpha(20),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: TerritorioColors.primary.withAlpha(60)),
                    ),
                    child: Text(
                      settings.language == 'es'
                          ? '🗺️ Conquistados ${session.territoryGainedSqm.toStringAsFixed(1)} m² de territorio'
                          : '🗺️ Conquered ${session.territoryGainedSqm.toStringAsFixed(1)} m² of territory',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: TerritorioColors.primary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PeriodStatCard extends StatelessWidget {
  const _PeriodStatCard({
    required this.label,
    required this.value,
    required this.decimals,
    required this.suffix,
    required this.icon,
  });

  final String label;
  final double value;
  final int decimals;
  final String suffix;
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
                Icon(icon, size: 14, color: TerritorioColors.textSecondary),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: TerritorioColors.textSecondary,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            AnimatedCounter(
              value: value,
              decimals: decimals,
              suffix: suffix,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: TerritorioColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RunHistoryCard extends StatelessWidget {
  const _RunHistoryCard({
    required this.session,
    required this.onTap,
  });

  final dynamic session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final settings = Provider.of<SettingsProvider>(context, listen: false);

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: TerritorioColors.primary.withAlpha(20),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.directions_run_rounded,
                  color: TerritorioColors.primary,
                  size: 20,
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
      ),
    );
  }
}

class _DetailMetricTile extends StatelessWidget {
  const _DetailMetricTile({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          value,
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          label.toUpperCase(),
          style: textTheme.bodySmall?.copyWith(
            fontSize: 9,
            color: TerritorioColors.textSecondary,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          ),
        ),
      ],
    );
  }
}
