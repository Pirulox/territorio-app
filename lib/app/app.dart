import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'router.dart';
import 'theme.dart';
import '../core/services/storage_service.dart';
import '../core/services/location_service.dart';
import '../core/services/territory_service.dart';
import '../core/services/achievement_service.dart';
import '../core/services/run_tracker_service.dart';
import '../core/services/settings_provider.dart';

/// ──────────────────────────────────────────────────────────────────────────────
/// TerritorioApp – Root MaterialApp with theme & router configuration
/// ──────────────────────────────────────────────────────────────────────────────
class TerritorioApp extends StatelessWidget {
  const TerritorioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<StorageService>(
          create: (_) => StorageService(),
        ),
        ChangeNotifierProvider<SettingsProvider>(
          create: (context) => SettingsProvider(
            Provider.of<StorageService>(context, listen: false),
          ),
        ),
        Provider<LocationService>(
          create: (_) => LocationService(),
        ),
        ProxyProvider<StorageService, TerritoryService>(
          update: (_, storage, previous) => previous ?? TerritoryService(storageService: storage),
        ),
        ProxyProvider<StorageService, AchievementService>(
          update: (_, storage, previous) => previous ?? AchievementService(storageService: storage),
        ),
        ChangeNotifierProxyProvider2<StorageService, LocationService, RunTrackerService>(
          create: (context) => RunTrackerService(
            storageService: Provider.of<StorageService>(context, listen: false),
            locationService: Provider.of<LocationService>(context, listen: false),
          ),
          update: (_, storage, location, previous) => previous ?? RunTrackerService(
            storageService: storage,
            locationService: location,
          ),
        ),
      ],
      child: MaterialApp.router(
        title: 'Territorio',
        debugShowCheckedModeBanner: false,
        theme: buildTerritorioTheme(),
        routerConfig: appRouter,
      ),
    );
  }
}
