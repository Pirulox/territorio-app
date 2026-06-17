import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/services/achievement_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/territory_service.dart';
import '../../core/services/settings_provider.dart';
import '../../core/utils/texts.dart';
import '../../core/models/user_profile.dart';
import '../../widgets/achievement_badge.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  void _showEditProfileDialog(BuildContext context, UserProfile profile) {
    final nameController = TextEditingController(text: profile.name);
    final emailController = TextEditingController(text: profile.email);
    final passwordController = TextEditingController(text: profile.password);
    final ageController = TextEditingController(text: profile.age.toString());

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: TerritorioColors.surface,
          title: Text(Texts.get(context, 'edit_profile')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: TerritorioColors.textPrimary),
                  decoration: InputDecoration(
                    labelText: Texts.get(context, 'name'),
                    labelStyle: const TextStyle(color: TerritorioColors.textSecondary),
                    enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: TerritorioColors.divider)),
                    focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: TerritorioColors.primary)),
                  ),
                ),
                TextField(
                  controller: emailController,
                  style: const TextStyle(color: TerritorioColors.textPrimary),
                  decoration: InputDecoration(
                    labelText: Texts.get(context, 'email'),
                    labelStyle: const TextStyle(color: TerritorioColors.textSecondary),
                    enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: TerritorioColors.divider)),
                    focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: TerritorioColors.primary)),
                  ),
                ),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  style: const TextStyle(color: TerritorioColors.textPrimary),
                  decoration: InputDecoration(
                    labelText: Texts.get(context, 'password'),
                    labelStyle: const TextStyle(color: TerritorioColors.textSecondary),
                    enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: TerritorioColors.divider)),
                    focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: TerritorioColors.primary)),
                  ),
                ),
                TextField(
                  controller: ageController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: TerritorioColors.textPrimary),
                  decoration: InputDecoration(
                    labelText: Texts.get(context, 'age'),
                    labelStyle: const TextStyle(color: TerritorioColors.textSecondary),
                    enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: TerritorioColors.divider)),
                    focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: TerritorioColors.primary)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(Texts.get(context, 'cancel'), style: const TextStyle(color: TerritorioColors.textSecondary)),
            ),
            TextButton(
              onPressed: () async {
                HapticFeedback.lightImpact();
                final storage = Provider.of<StorageService>(context, listen: false);
                final age = int.tryParse(ageController.text.trim()) ?? profile.age;
                final updatedProfile = UserProfile(
                  name: nameController.text.trim(),
                  email: emailController.text.trim(),
                  password: passwordController.text.trim(),
                  age: age,
                  isRegistered: true,
                );
                await storage.saveUserProfile(updatedProfile);
                if (context.mounted) {
                  Navigator.pop(context);
                  setState(() {});
                }
              },
              child: Text(Texts.get(context, 'save'), style: const TextStyle(color: TerritorioColors.primary)),
            ),
          ],
        );
      },
    );
  }

  void _showResetConfirmDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: TerritorioColors.surface,
          title: Text(Texts.get(context, 'reset_button')),
          content: Text(
            Texts.get(context, 'confirm_delete'),
            style: const TextStyle(color: TerritorioColors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(Texts.get(context, 'cancel'), style: const TextStyle(color: TerritorioColors.textPrimary)),
            ),
            TextButton(
              onPressed: () async {
                HapticFeedback.heavyImpact();
                final storage = Provider.of<StorageService>(context, listen: false);
                final territory = Provider.of<TerritoryService>(context, listen: false);
                await storage.clearAll();
                await territory.clearTerritories();
                if (context.mounted) {
                  Navigator.pop(context);
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(Texts.get(context, 'app_data_reset_success')),
                      backgroundColor: TerritorioColors.primaryDark,
                    ),
                  );
                }
              },
              child: Text(Texts.get(context, 'reset_button'), style: const TextStyle(color: TerritorioColors.error)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final storage = Provider.of<StorageService>(context);
    final achievementService = Provider.of<AchievementService>(context);
    final settings = Provider.of<SettingsProvider>(context);

    final stats = storage.getUserStats();
    final profile = storage.getUserProfile() ??
        UserProfile(
          name: stats.userName.isEmpty ? 'Runner' : stats.userName,
          email: '',
          password: '',
          age: 0,
        );

    final achievements = achievementService.getAchievementsWithStatus();

    final textTheme = Theme.of(context).textTheme;
    final displayName = profile.name.isEmpty ? 'Runner' : profile.name;
    final initials = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'R';

    return Scaffold(
      appBar: AppBar(
        title: Text(Texts.get(context, 'profile_title')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ── Avatar & Username ────────────────────────────────────────────
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: TerritorioColors.primary.withAlpha(20),
                        border: Border.all(color: TerritorioColors.primary, width: 2.0),
                        boxShadow: [
                          BoxShadow(
                            color: TerritorioColors.primary.withAlpha(50),
                            blurRadius: 16.0,
                          )
                        ],
                      ),
                      child: Center(
                        child: Text(
                          initials,
                          style: textTheme.displayMedium?.copyWith(
                            color: TerritorioColors.primary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          displayName,
                          style: textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: TerritorioColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.edit_rounded, size: 18, color: TerritorioColors.primary),
                          onPressed: () => _showEditProfileDialog(context, profile),
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.zero,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Level Progress Bar ──────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: TerritorioColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: TerritorioColors.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${Texts.get(context, 'level')} ${stats.level}',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: TerritorioColors.textPrimary,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Text(
                          '${stats.xp} / ${stats.xpForNextLevel} XP',
                          style: textTheme.bodySmall?.copyWith(
                            color: TerritorioColors.textSecondary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: stats.levelProgress,
                        minHeight: 10,
                        backgroundColor: TerritorioColors.surfaceVariant,
                        valueColor: const AlwaysStoppedAnimation<Color>(TerritorioColors.primary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // ── Settings Card ──────────────────────────────────────────────
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  Texts.get(context, 'settings').toUpperCase(),
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: TerritorioColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: TerritorioColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: TerritorioColors.divider),
                ),
                child: Column(
                  children: [
                    // Language selection
                    ListTile(
                      leading: const Icon(Icons.language_rounded, color: TerritorioColors.primary),
                      title: Text(Texts.get(context, 'language')),
                      trailing: DropdownButton<String>(
                        dropdownColor: TerritorioColors.surfaceVariant,
                        value: settings.language,
                        underline: const SizedBox(),
                        style: const TextStyle(color: TerritorioColors.textPrimary, fontWeight: FontWeight.bold),
                        items: [
                          DropdownMenuItem(
                            value: 'es',
                            child: Text(Texts.get(context, 'spanish')),
                          ),
                          DropdownMenuItem(
                            value: 'en',
                            child: Text(Texts.get(context, 'english')),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            settings.setLanguage(val);
                          }
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    // Map Style selection
                    ListTile(
                      leading: const Icon(Icons.map_rounded, color: TerritorioColors.primary),
                      title: Text(Texts.get(context, 'map_style')),
                      trailing: DropdownButton<MapStyle>(
                        dropdownColor: TerritorioColors.surfaceVariant,
                        value: settings.mapStyle,
                        underline: const SizedBox(),
                        style: const TextStyle(color: TerritorioColors.textPrimary, fontWeight: FontWeight.bold),
                        items: [
                          DropdownMenuItem(
                            value: MapStyle.dark,
                            child: Text(Texts.get(context, 'map_style_dark')),
                          ),
                          DropdownMenuItem(
                            value: MapStyle.satellite,
                            child: Text(Texts.get(context, 'map_style_classic')),
                          ),
                          DropdownMenuItem(
                            value: MapStyle.classic,
                            child: Text(Texts.get(context, 'map_style_street')),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            settings.setMapStyle(val);
                          }
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    // Units selection
                    ListTile(
                      leading: const Icon(Icons.square_foot_rounded, color: TerritorioColors.primary),
                      title: Text(Texts.get(context, 'units')),
                      trailing: DropdownButton<DistanceUnit>(
                        dropdownColor: TerritorioColors.surfaceVariant,
                        value: settings.distanceUnit,
                        underline: const SizedBox(),
                        style: const TextStyle(color: TerritorioColors.textPrimary, fontWeight: FontWeight.bold),
                        items: [
                          DropdownMenuItem(
                            value: DistanceUnit.km,
                            child: Text(Texts.get(context, 'units_metric')),
                          ),
                          DropdownMenuItem(
                            value: DistanceUnit.mi,
                            child: Text(Texts.get(context, 'units_imperial')),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            settings.setDistanceUnit(val);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // ── Achievements Title ───────────────────────────────────────────
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  Texts.get(context, 'achievements').toUpperCase(),
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: TerritorioColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ── Grid of Badges ───────────────────────────────────────────────
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: achievements.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 20,
                  childAspectRatio: 0.72,
                ),
                itemBuilder: (context, index) {
                  return AchievementBadge(
                    achievement: achievements[index],
                    size: 60,
                  );
                },
              ),
              const SizedBox(height: 32),

              // ── Danger Zone Card ─────────────────────────────────────────────
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  Texts.get(context, 'danger_zone'),
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: TerritorioColors.error,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: TerritorioColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: TerritorioColors.error.withAlpha(50)),
                ),
                child: ListTile(
                  leading: const Icon(Icons.restart_alt_rounded, color: TerritorioColors.error),
                  title: Text(
                    Texts.get(context, 'reset_button'),
                    style: const TextStyle(color: TerritorioColors.error, fontWeight: FontWeight.bold),
                  ),
                  onTap: () => _showResetConfirmDialog(context),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
