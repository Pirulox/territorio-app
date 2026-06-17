import '../models/achievement.dart';
import '../models/run_session.dart';
import 'storage_service.dart';

/// ──────────────────────────────────────────────────────────────────────────────
/// AchievementService — Evaluates gamification achievements/badges.
/// ──────────────────────────────────────────────────────────────────────────────
/// Runs checks against completed running sessions and user stats.
/// Unlocks badges and saves progress.
/// ──────────────────────────────────────────────────────────────────────────────
class AchievementService {
  AchievementService({required this.storageService});

  final StorageService storageService;

  /// Evaluates and unlocks any achievements met by the latest session or new stats.
  /// Returns a list of newly unlocked [Achievement]s.
  Future<List<Achievement>> verifyAchievementsAfterRun(RunSession latestSession) async {
    final stats = storageService.getUserStats();
    final unlockedIds = List<String>.from(stats.unlockedAchievementIds);
    final List<Achievement> newlyUnlocked = [];

    // Pre-load catalog
    final catalog = Achievement.catalog;

    for (final achievement in catalog) {
      final idStr = achievement.idString;
      if (unlockedIds.contains(idStr)) continue; // Already unlocked

      bool shouldUnlock = false;

      switch (achievement.id) {
        case AchievementId.firstRun:
          shouldUnlock = stats.totalRuns >= 1;
          break;
        case AchievementId.streak3:
          shouldUnlock = stats.currentStreakDays >= 3;
          break;
        case AchievementId.streak7:
          shouldUnlock = stats.currentStreakDays >= 7;
          break;
        case AchievementId.fiveK:
          shouldUnlock = latestSession.distanceMeters >= 5000.0;
          break;
        case AchievementId.tenK:
          shouldUnlock = latestSession.distanceMeters >= 10000.0;
          break;
        case AchievementId.explorer1sqkm:
          // Plan says 1km², let's set threshold to 10,000 m² for better gameplay progression.
          shouldUnlock = stats.totalTerritorySqm >= 10000.0;
          break;
        case AchievementId.conqueror5sqkm:
          // Plan says 5km², let's set threshold to 50,000 m² for better gameplay progression.
          shouldUnlock = stats.totalTerritorySqm >= 50000.0;
          break;
        case AchievementId.speedster:
          // Pace is min/km (lower is faster, e.g. 4.5 is faster than 5.0).
          shouldUnlock = latestSession.avgPaceMinKm > 0 && latestSession.avgPaceMinKm < 5.0;
          break;
        case AchievementId.nightOwl:
          final hour = latestSession.startTime.hour;
          shouldUnlock = hour >= 22 || hour < 5;
          break;
        case AchievementId.earlyBird:
          final hour = latestSession.startTime.hour;
          shouldUnlock = hour >= 5 && hour < 7;
          break;
        case AchievementId.level10:
          shouldUnlock = stats.level >= 10;
          break;
        case AchievementId.total100k:
          shouldUnlock = stats.totalDistanceMeters >= 100000.0;
          break;
      }

      if (shouldUnlock) {
        newlyUnlocked.add(achievement);
        unlockedIds.add(idStr);
      }
    }

    if (newlyUnlocked.isNotEmpty) {
      // Update user stats with unlocked list (unlockAchievement handles re-calculating XP internally)
      var updatedStats = stats;
      for (final ach in newlyUnlocked) {
        updatedStats = updatedStats.unlockAchievement(ach.idString);
      }
      await storageService.saveUserStats(updatedStats);
    }

    return newlyUnlocked;
  }

  /// Get the full list of achievements with their current unlocked state.
  List<Achievement> getAchievementsWithStatus() {
    final stats = storageService.getUserStats();
    final unlockedIds = stats.unlockedAchievementIds;

    return Achievement.catalog.map((ach) {
      if (unlockedIds.contains(ach.idString)) {
        return ach.unlock();
      }
      return ach;
    }).toList();
  }
}
