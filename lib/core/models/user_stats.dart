/// ──────────────────────────────────────────────────────────────────────────────
/// UserStats — Accumulated stats across all runs.
/// ──────────────────────────────────────────────────────────────────────────────

class UserStats {
  const UserStats({
    this.userName = '',
    this.totalDistanceMeters = 0,
    this.totalRuns = 0,
    this.totalElapsedTime = Duration.zero,
    this.currentStreakDays = 0,
    this.longestStreakDays = 0,
    this.bestPaceMinKm = 0,
    this.totalTerritorySqm = 0,
    this.totalCaloriesBurned = 0,
    this.xp = 0,
    this.lastRunDate,
    this.unlockedAchievementIds = const [],
  });

  final String userName;
  final double totalDistanceMeters;
  final int totalRuns;
  final Duration totalElapsedTime;
  final int currentStreakDays;
  final int longestStreakDays;
  final double bestPaceMinKm;
  final double totalTerritorySqm;
  final double totalCaloriesBurned;
  final int xp;
  final DateTime? lastRunDate;
  final List<String> unlockedAchievementIds;

  // ── Derived values ───────────────────────────────────────────────────────

  double get totalDistanceKm => totalDistanceMeters / 1000;
  double get totalTerritorySqKm => totalTerritorySqm / 1e6;

  /// Level = floor(sqrt(xp / 100)).
  int get level {
    if (xp <= 0) return 1;
    final l = _sqrt(xp ~/ 100);
    return l < 1 ? 1 : l;
  }

  /// XP needed for the next level.
  int get xpForNextLevel => (level + 1) * (level + 1) * 100;

  /// Progress fraction [0..1] towards the next level.
  double get levelProgress {
    final currentLevelXp = level * level * 100;
    final nextLevelXp = xpForNextLevel;
    final range = nextLevelXp - currentLevelXp;
    if (range <= 0) return 0;
    return ((xp - currentLevelXp) / range).clamp(0.0, 1.0);
  }

  static int _sqrt(int n) {
    if (n < 0) return 0;
    int x = n;
    int y = (x + 1) ~/ 2;
    while (y < x) {
      x = y;
      y = (x + n ~/ x) ~/ 2;
    }
    return x;
  }

  // ── Serialization ────────────────────────────────────────────────────────

  Map<String, dynamic> toJson() => {
    'userName': userName,
    'totalDistanceMeters': totalDistanceMeters,
    'totalRuns': totalRuns,
    'totalElapsedTimeMs': totalElapsedTime.inMilliseconds,
    'currentStreakDays': currentStreakDays,
    'longestStreakDays': longestStreakDays,
    'bestPaceMinKm': bestPaceMinKm,
    'totalTerritorySqm': totalTerritorySqm,
    'totalCaloriesBurned': totalCaloriesBurned,
    'xp': xp,
    'lastRunDate': lastRunDate?.toIso8601String(),
    'unlockedAchievementIds': unlockedAchievementIds,
  };

  factory UserStats.fromJson(Map<String, dynamic> json) => UserStats(
    userName: json['userName'] as String? ?? '',
    totalDistanceMeters: (json['totalDistanceMeters'] as num?)?.toDouble() ?? 0,
    totalRuns: json['totalRuns'] as int? ?? 0,
    totalElapsedTime: Duration(
      milliseconds: json['totalElapsedTimeMs'] as int? ?? 0,
    ),
    currentStreakDays: json['currentStreakDays'] as int? ?? 0,
    longestStreakDays: json['longestStreakDays'] as int? ?? 0,
    bestPaceMinKm: (json['bestPaceMinKm'] as num?)?.toDouble() ?? 0,
    totalTerritorySqm: (json['totalTerritorySqm'] as num?)?.toDouble() ?? 0,
    totalCaloriesBurned: (json['totalCaloriesBurned'] as num?)?.toDouble() ?? 0,
    xp: json['xp'] as int? ?? 0,
    lastRunDate: json['lastRunDate'] != null
        ? DateTime.parse(json['lastRunDate'] as String)
        : null,
    unlockedAchievementIds: (json['unlockedAchievementIds'] as List?)
            ?.cast<String>() ??
        [],
  );

  UserStats copyWith({
    String? userName,
    double? totalDistanceMeters,
    int? totalRuns,
    Duration? totalElapsedTime,
    int? currentStreakDays,
    int? longestStreakDays,
    double? bestPaceMinKm,
    double? totalTerritorySqm,
    double? totalCaloriesBurned,
    int? xp,
    DateTime? lastRunDate,
    List<String>? unlockedAchievementIds,
  }) {
    return UserStats(
      userName: userName ?? this.userName,
      totalDistanceMeters: totalDistanceMeters ?? this.totalDistanceMeters,
      totalRuns: totalRuns ?? this.totalRuns,
      totalElapsedTime: totalElapsedTime ?? this.totalElapsedTime,
      currentStreakDays: currentStreakDays ?? this.currentStreakDays,
      longestStreakDays: longestStreakDays ?? this.longestStreakDays,
      bestPaceMinKm: bestPaceMinKm ?? this.bestPaceMinKm,
      totalTerritorySqm: totalTerritorySqm ?? this.totalTerritorySqm,
      totalCaloriesBurned: totalCaloriesBurned ?? this.totalCaloriesBurned,
      xp: xp ?? this.xp,
      lastRunDate: lastRunDate ?? this.lastRunDate,
      unlockedAchievementIds:
          unlockedAchievementIds ?? this.unlockedAchievementIds,
    );
  }

  /// Cumulative helper to add a run session statistics.
  UserStats addRun({
    required double distanceKm,
    required double paceMinKm,
    required double calories,
    required double territorySqm,
    required DateTime runDate,
  }) {
    final newTotalRuns = totalRuns + 1;
    final newDistanceMeters = totalDistanceMeters + (distanceKm * 1000.0);
    final newTerritorySqm = totalTerritorySqm + territorySqm;
    final newCalories = totalCaloriesBurned + calories;

    // Streak logic
    int newStreak = currentStreakDays;
    if (lastRunDate == null) {
      newStreak = 1;
    } else {
      final difference = runDate.difference(lastRunDate!).inDays;
      if (difference == 1) {
        newStreak += 1;
      } else if (difference > 1) {
        newStreak = 1;
      }
      // If difference is 0 (same day), streak remains the same.
    }
    final newLongestStreak = newStreak > longestStreakDays ? newStreak : longestStreakDays;

    // Best pace logic (lower is better, but must be > 0 to be valid)
    double newBestPace = bestPaceMinKm;
    if (paceMinKm > 0) {
      if (newBestPace == 0 || paceMinKm < newBestPace) {
        newBestPace = paceMinKm;
      }
    }

    // XP calculation: (km * 100) + (sqm * 0.01) + (achievements * 500)
    final double totalKm = newDistanceMeters / 1000.0;
    final newXp = (totalKm * 100).toInt() + (newTerritorySqm * 0.01).toInt() + (unlockedAchievementIds.length * 500);

    return copyWith(
      totalRuns: newTotalRuns,
      totalDistanceMeters: newDistanceMeters,
      totalTerritorySqm: newTerritorySqm,
      totalCaloriesBurned: newCalories,
      currentStreakDays: newStreak,
      longestStreakDays: newLongestStreak,
      bestPaceMinKm: newBestPace,
      lastRunDate: runDate,
      xp: newXp,
    );
  }

  /// Unlock an achievement and recalculate XP.
  UserStats unlockAchievement(String achievementId) {
    if (unlockedAchievementIds.contains(achievementId)) return this;
    final newUnlocked = List<String>.from(unlockedAchievementIds)..add(achievementId);
    
    // Recalculate XP
    final double totalKm = totalDistanceMeters / 1000.0;
    final newXp = (totalKm * 100).toInt() + (totalTerritorySqm * 0.01).toInt() + (newUnlocked.length * 500);
    
    return copyWith(
      unlockedAchievementIds: newUnlocked,
      xp: newXp,
    );
  }
}
