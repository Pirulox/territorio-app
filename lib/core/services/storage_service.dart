/// ──────────────────────────────────────────────────────────────────────────────
/// StorageService — Local persistence layer using Hive.
/// ──────────────────────────────────────────────────────────────────────────────
/// All data is stored as JSON maps inside Hive boxes.
/// This keeps the storage layer simple (no code generation / adapters needed).
/// ──────────────────────────────────────────────────────────────────────────────

import 'dart:convert';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../models/run_session.dart';
import '../models/territory_zone.dart';
import '../models/user_stats.dart';
import '../models/user_profile.dart';

class StorageService {
  static const _runSessionsBox = 'run_sessions';
  static const _territoryZonesBox = 'territory_zones';
  static const _userStatsBox = 'user_stats';
  static const _userStatsKey = 'stats';

  /// Must be called once before any other method (in main.dart).
  static Future<void> initialize() async {
    await Hive.initFlutter();
    await Hive.openBox<String>(_runSessionsBox);
    await Hive.openBox<String>(_territoryZonesBox);
    await Hive.openBox<String>(_userStatsBox);
  }

  // ── Run Sessions ─────────────────────────────────────────────────────────

  Box<String> get _sessions => Hive.box<String>(_runSessionsBox);

  Future<void> saveRunSession(RunSession session) async {
    await _sessions.put(session.id, jsonEncode(session.toJson()));
  }

  List<RunSession> getAllRunSessions() {
    return _sessions.values
        .map((json) => RunSession.fromJson(
            jsonDecode(json) as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => b.startTime.compareTo(a.startTime)); // newest first
  }

  RunSession? getRunSession(String id) {
    final json = _sessions.get(id);
    if (json == null) return null;
    return RunSession.fromJson(jsonDecode(json) as Map<String, dynamic>);
  }

  Future<void> deleteRunSession(String id) async {
    await _sessions.delete(id);
  }

  // ── Territory Zones ──────────────────────────────────────────────────────

  Box<String> get _zones => Hive.box<String>(_territoryZonesBox);

  Future<void> saveTerritoryZone(TerritoryZone zone) async {
    await _zones.put(zone.id, jsonEncode(zone.toJson()));
  }

  List<TerritoryZone> getAllTerritoryZones() {
    return _zones.values
        .map((json) => TerritoryZone.fromJson(
            jsonDecode(json) as Map<String, dynamic>))
        .toList();
  }

  Future<void> deleteTerritoryZone(String id) async {
    await _zones.delete(id);
  }

  // ── User Stats ───────────────────────────────────────────────────────────

  Box<String> get _statsBox => Hive.box<String>(_userStatsBox);

  UserStats getUserStats() {
    final json = _statsBox.get(_userStatsKey);
    if (json == null) return const UserStats();
    return UserStats.fromJson(jsonDecode(json) as Map<String, dynamic>);
  }

  Future<void> saveUserStats(UserStats stats) async {
    await _statsBox.put(_userStatsKey, jsonEncode(stats.toJson()));
  }

  // ── User Profile & Settings ──────────────────────────────────────────────
  static const _userProfileKey = 'profile';

  bool isUserRegistered() {
    final profile = getUserProfile();
    return profile != null && profile.isRegistered;
  }

  UserProfile? getUserProfile() {
    final json = _statsBox.get(_userProfileKey);
    if (json == null) return null;
    return UserProfile.fromJson(jsonDecode(json) as Map<String, dynamic>);
  }

  Future<void> saveUserProfile(UserProfile profile) async {
    await _statsBox.put(_userProfileKey, jsonEncode(profile.toJson()));
    // Also sync to UserStats to update userName across the app
    final stats = getUserStats();
    await saveUserStats(stats.copyWith(userName: profile.name));
  }

  Future<void> saveSetting(String key, String value) async {
    await _statsBox.put(key, value);
  }

  String? getSetting(String key) {
    return _statsBox.get(key);
  }

  // ── Utilities ────────────────────────────────────────────────────────────

  /// Wipe all stored data (for debug / reset).
  Future<void> clearAll() async {
    await _sessions.clear();
    await _zones.clear();
    await _statsBox.clear();
  }
}
