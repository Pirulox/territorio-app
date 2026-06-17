import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:google_fonts/google_fonts.dart';

/// ──────────────────────────────────────────────────────────────────────────────
/// Territorio – Design Tokens & Theme Configuration
/// ──────────────────────────────────────────────────────────────────────────────
/// Design philosophy:
///   • Deep‐black canvas (#0E0E0E) to maximize contrast and feel premium.
///   • Electric green accents (#00E676 / #00C853) for energy & gamification cues.
///   • Inter font family for clean, modern readability.
///   • Material 3 tokens ensure consistency across every surface & component.
/// ──────────────────────────────────────────────────────────────────────────────

abstract final class TerritorioColors {
  // ── Background tones ──────────────────────────────────────────────────────
  static const Color background = Color(0xFF0E0E0E);
  static const Color surface = Color(0xFF161616);
  static const Color surfaceVariant = Color(0xFF1E1E1E);
  static const Color surfaceElevated = Color(0xFF242424);

  // ── Accent palette ────────────────────────────────────────────────────────
  static const Color primary = Color(0xFF00E676); // vibrant electric green
  static const Color primaryDark = Color(0xFF00C853); // darker green accent
  static const Color primaryMuted = Color(0x3300E676); // 20 % opacity – glows

  // ── Text hierarchy ────────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB0B0B0);
  static const Color textDisabled = Color(0xFF616161);

  // ── Semantic colors ───────────────────────────────────────────────────────
  static const Color success = Color(0xFF00E676);
  static const Color warning = Color(0xFFFFB74D);
  static const Color error = Color(0xFFCF6679);
  static const Color info = Color(0xFF64B5F6);

  // ── Utility ───────────────────────────────────────────────────────────────
  static const Color divider = Color(0xFF2A2A2A);
  static const Color shimmer = Color(0xFF333333);
}

/// Builds the app‑wide [ThemeData] using Material 3 and our design tokens.
ThemeData buildTerritorioTheme() {
  // Use Inter as the base font family.
  final textTheme = GoogleFonts.interTextTheme(
    const TextTheme(
      displayLarge: TextStyle(
        fontSize: 56,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.5,
        color: TerritorioColors.textPrimary,
      ),
      displayMedium: TextStyle(
        fontSize: 44,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: TerritorioColors.textPrimary,
      ),
      headlineLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        color: TerritorioColors.textPrimary,
      ),
      headlineMedium: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        color: TerritorioColors.textPrimary,
      ),
      headlineSmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: TerritorioColors.textPrimary,
      ),
      titleLarge: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: TerritorioColors.textPrimary,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.15,
        color: TerritorioColors.textPrimary,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
        color: TerritorioColors.textSecondary,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.5,
        color: TerritorioColors.textSecondary,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.25,
        color: TerritorioColors.textSecondary,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.4,
        color: TerritorioColors.textDisabled,
      ),
      labelLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: TerritorioColors.background,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        color: TerritorioColors.textSecondary,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.5,
        color: TerritorioColors.textDisabled,
      ),
    ),
  );

  // Custom color scheme derived from our palette rather than `fromSeed`
  // so we have full control over every slot.
  const colorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: TerritorioColors.primary,
    onPrimary: TerritorioColors.background,
    primaryContainer: TerritorioColors.primaryDark,
    onPrimaryContainer: TerritorioColors.textPrimary,
    secondary: TerritorioColors.primaryDark,
    onSecondary: TerritorioColors.background,
    secondaryContainer: TerritorioColors.surfaceVariant,
    onSecondaryContainer: TerritorioColors.textPrimary,
    surface: TerritorioColors.surface,
    onSurface: TerritorioColors.textPrimary,
    surfaceContainerHighest: TerritorioColors.surfaceVariant,
    error: TerritorioColors.error,
    onError: TerritorioColors.background,
    outline: TerritorioColors.divider,
    shadow: Colors.black,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: TerritorioColors.background,
    textTheme: textTheme,

    // ── App Bar ───────────────────────────────────────────────────────────
    appBarTheme: const AppBarTheme(
      backgroundColor: TerritorioColors.background,
      foregroundColor: TerritorioColors.textPrimary,
      elevation: 0,
      centerTitle: true,
    ),

    // ── Elevated Button ───────────────────────────────────────────────────
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: TerritorioColors.primary,
        foregroundColor: TerritorioColors.background,
        padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
        elevation: 0,
      ),
    ),

    // ── Card ──────────────────────────────────────────────────────────────
    cardTheme: CardThemeData(
      color: TerritorioColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: TerritorioColors.divider.withAlpha(100),
          width: 0.5,
        ),
      ),
      margin: EdgeInsets.zero,
    ),

    // ── Progress Indicator ────────────────────────────────────────────────
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: TerritorioColors.primary,
      linearTrackColor: TerritorioColors.surfaceVariant,
    ),

    // ── Icon ──────────────────────────────────────────────────────────────
    iconTheme: const IconThemeData(
      color: TerritorioColors.textPrimary,
      size: 24,
    ),

    // ── Divider ───────────────────────────────────────────────────────────
    dividerTheme: const DividerThemeData(
      color: TerritorioColors.divider,
      thickness: 0.5,
    ),

    // ── Page transitions – elegant fade + slide ──────────────────────────
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}
