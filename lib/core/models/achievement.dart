/// ──────────────────────────────────────────────────────────────────────────────
/// Achievement — Definition + unlock state for gamification badges.
/// ──────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';

/// All available achievement definitions.
enum AchievementId {
  firstRun,
  streak3,
  streak7,
  fiveK,
  tenK,
  explorer1sqkm,
  conqueror5sqkm,
  speedster,
  nightOwl,
  earlyBird,
  level10,
  total100k,
}

class Achievement {
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    this.isUnlocked = false,
    this.unlockedAt,
  });

  final AchievementId id;
  final String title;
  final String description;
  final IconData icon;
  final bool isUnlocked;
  final DateTime? unlockedAt;

  String get idString => id.name;

  Achievement unlock() => Achievement(
    id: id,
    title: title,
    description: description,
    icon: icon,
    isUnlocked: true,
    unlockedAt: DateTime.now(),
  );

  // ── Catalog ──────────────────────────────────────────────────────────────

  static List<Achievement> get catalog => [
    const Achievement(
      id: AchievementId.firstRun,
      title: 'First Steps',
      description: 'Complete your first run',
      icon: Icons.directions_run_rounded,
    ),
    const Achievement(
      id: AchievementId.streak3,
      title: 'On Fire',
      description: 'Run 3 days in a row',
      icon: Icons.local_fire_department_rounded,
    ),
    const Achievement(
      id: AchievementId.streak7,
      title: 'Unstoppable',
      description: 'Run 7 days in a row',
      icon: Icons.whatshot_rounded,
    ),
    const Achievement(
      id: AchievementId.fiveK,
      title: '5K Club',
      description: 'Complete a 5+ km run',
      icon: Icons.emoji_events_rounded,
    ),
    const Achievement(
      id: AchievementId.tenK,
      title: '10K Club',
      description: 'Complete a 10+ km run',
      icon: Icons.military_tech_rounded,
    ),
    const Achievement(
      id: AchievementId.explorer1sqkm,
      title: 'Explorer',
      description: 'Conquer 1 km² of territory',
      icon: Icons.explore_rounded,
    ),
    const Achievement(
      id: AchievementId.conqueror5sqkm,
      title: 'Conqueror',
      description: 'Conquer 5 km² of territory',
      icon: Icons.public_rounded,
    ),
    const Achievement(
      id: AchievementId.speedster,
      title: 'Speedster',
      description: 'Average pace under 5:00/km',
      icon: Icons.bolt_rounded,
    ),
    const Achievement(
      id: AchievementId.nightOwl,
      title: 'Night Owl',
      description: 'Complete a run between 22:00–05:00',
      icon: Icons.nightlight_round,
    ),
    const Achievement(
      id: AchievementId.earlyBird,
      title: 'Early Bird',
      description: 'Complete a run before 07:00',
      icon: Icons.wb_sunny_rounded,
    ),
    const Achievement(
      id: AchievementId.level10,
      title: 'Veteran',
      description: 'Reach level 10',
      icon: Icons.star_rounded,
    ),
    const Achievement(
      id: AchievementId.total100k,
      title: '100K Legend',
      description: 'Accumulate 100 km total distance',
      icon: Icons.diamond_rounded,
    ),
  ];
}
