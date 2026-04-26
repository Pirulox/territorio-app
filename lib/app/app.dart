import 'package:flutter/material.dart';

import 'theme.dart';
import '../screens/home/home_screen.dart';

/// ──────────────────────────────────────────────────────────────────────────────
/// TerritorioApp – Root MaterialApp with theme & route configuration
/// ──────────────────────────────────────────────────────────────────────────────
/// Navigation strategy:
///   Using named routes via [onGenerateRoute] to keep things declarative and
///   easy to extend when additional screens are added (e.g. run session, map,
///   profile, stats). Migrate to `go_router` when deep‑link / nested nav is
///   needed – the route‑name strings below stay compatible.
/// ──────────────────────────────────────────────────────────────────────────────

class TerritorioApp extends StatelessWidget {
  const TerritorioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Territorio',
      debugShowCheckedModeBanner: false,
      theme: buildTerritorioTheme(),
      initialRoute: RouteNames.home,
      onGenerateRoute: _onGenerateRoute,
    );
  }

  /// Centralized route factory – keeps screen imports out of [main.dart].
  static Route<dynamic>? _onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case RouteNames.home:
        return MaterialPageRoute(
          builder: (_) => const HomeScreen(),
          settings: settings,
        );
      // TODO: Add future routes here:
      // case RouteNames.runSession:
      //   return MaterialPageRoute(builder: (_) => const RunSessionScreen());
      // case RouteNames.stats:
      //   return MaterialPageRoute(builder: (_) => const StatsScreen());
      default:
        // Fallback – prevents blank screen on unknown route.
        return MaterialPageRoute(
          builder: (_) => const HomeScreen(),
          settings: settings,
        );
    }
  }
}

/// Route name constants – single source of truth for all navigation strings.
abstract final class RouteNames {
  static const String home = '/';
  static const String runSession = '/run-session';
  static const String stats = '/stats';
  static const String profile = '/profile';
  static const String map = '/map';
}
