import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app/theme.dart';
import '../core/utils/texts.dart';

/// ──────────────────────────────────────────────────────────────────────────────
/// BottomNavShell — Persistent bottom navigation bar wrapping the main tabs.
/// ──────────────────────────────────────────────────────────────────────────────
/// Design:
///   • Semi-transparent dark background with blur (glassmorphism).
///   • Active tab icon glows in electric green with a scale-up animation.
///   • Sits inside GoRouter's ShellRoute so tab state is preserved.
/// ──────────────────────────────────────────────────────────────────────────────

class BottomNavShell extends StatelessWidget {
  const BottomNavShell({super.key, required this.child});

  final Widget child;

  static const _tabs = [
    _TabItem(path: '/home', icon: Icons.home_rounded, labelKey: 'home'),
    _TabItem(path: '/map', icon: Icons.map_rounded, labelKey: 'map'),
    _TabItem(path: '/stats', icon: Icons.bar_chart_rounded, labelKey: 'stats'),
    _TabItem(path: '/profile', icon: Icons.person_rounded, labelKey: 'profile'),
  ];

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    for (int i = 0; i < _tabs.length; i++) {
      if (location.startsWith(_tabs[i].path)) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final current = _currentIndex(context);

    return Scaffold(
      body: child,
      extendBody: true,
      bottomNavigationBar: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            decoration: BoxDecoration(
              color: TerritorioColors.background.withAlpha(210),
              border: Border(
                top: BorderSide(
                  color: TerritorioColors.divider.withAlpha(80),
                  width: 0.5,
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(_tabs.length, (i) {
                    final tab = _tabs[i];
                    final isActive = i == current;
                    return _NavBarItem(
                      icon: tab.icon,
                      label: Texts.get(context, tab.labelKey),
                      isActive: isActive,
                      onTap: () {
                        if (i != current) context.go(tab.path);
                      },
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem {
  const _TabItem({
    required this.path,
    required this.icon,
    required this.labelKey,
  });

  final String path;
  final IconData icon;
  final String labelKey;
}

class _NavBarItem extends StatelessWidget {
  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: isActive ? 16 : 12,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: isActive
              ? TerritorioColors.primary.withAlpha(20)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: isActive ? 1.15 : 1.0,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              child: Icon(
                icon,
                size: 24,
                color: isActive
                    ? TerritorioColors.primary
                    : TerritorioColors.textDisabled,
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              child: isActive
                  ? Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: TerritorioColors.primary,
                          letterSpacing: 0.3,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
