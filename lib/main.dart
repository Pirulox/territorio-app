import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app.dart';

/// ──────────────────────────────────────────────────────────────────────────────
/// Territorio – Entry Point
/// ──────────────────────────────────────────────────────────────────────────────
/// Keeps the root as thin as possible: system chrome setup + app launch.
/// All theming, routing and screen logic lives in dedicated modules.
/// ──────────────────────────────────────────────────────────────────────────────

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Force dark status/navigation bars to match our dark canvas.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0E0E0E),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const TerritorioApp());
}
