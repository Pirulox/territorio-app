import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/services/storage_service.dart';
import '../../screens/auth/register_screen.dart';
import '../../screens/home/home_screen.dart';
import '../../screens/map/territory_map_screen.dart';
import '../../screens/stats/stats_screen.dart';
import '../../screens/profile/profile_screen.dart';
import '../../screens/run_session/run_countdown_screen.dart';
import '../../screens/run_session/run_session_screen.dart';
import '../../screens/run_session/run_summary_screen.dart';
import '../../widgets/bottom_nav_shell.dart';

/// ──────────────────────────────────────────────────────────────────────────────
/// App Router — Declarative routing with GoRouter.
/// ──────────────────────────────────────────────────────────────────────────────
/// Navigation structure:
///   • ShellRoute wraps the 4 main tabs (Home, Map, Stats, Profile) with a
///     persistent bottom navigation bar.
///   • Run session routes sit outside the shell (no bottom nav during a run).
/// ──────────────────────────────────────────────────────────────────────────────

final rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final GoRouter appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: '/home',
  redirect: (context, state) {
    try {
      final storage = Provider.of<StorageService>(context, listen: false);
      final isRegistered = storage.isUserRegistered();
      final goingToRegister = state.matchedLocation == '/register';

      if (!isRegistered && !goingToRegister) {
        return '/register';
      }
      if (isRegistered && goingToRegister) {
        return '/home';
      }
    } catch (_) {}
    return null;
  },
  routes: [
    // ── Tabbed shell ─────────────────────────────────────────────────────
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (context, state, child) => BottomNavShell(child: child),
      routes: [
        GoRoute(
          path: '/home',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: HomeScreen(),
          ),
        ),
        GoRoute(
          path: '/map',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: TerritoryMapScreen(),
          ),
        ),
        GoRoute(
          path: '/stats',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: StatsScreen(),
          ),
        ),
        GoRoute(
          path: '/profile',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: ProfileScreen(),
          ),
        ),
      ],
    ),

    // ── Run session (outside shell — no bottom nav) ──────────────────────
    GoRoute(
      path: '/run/countdown',
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        child: const RunCountdownScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    ),
    GoRoute(
      path: '/run/session',
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        child: const RunSessionScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    ),
    GoRoute(
      path: '/run/summary',
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        child: const RunSummaryScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            )),
            child: child,
          );
        },
      ),
    ),
    GoRoute(
      path: '/register',
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (context, state) => const NoTransitionPage(
        child: RegisterScreen(),
      ),
    ),
  ],
);
