import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app.dart';
import 'core/services/storage_service.dart';

/// ──────────────────────────────────────────────────────────────────────────────
/// Territorio – Entry Point
/// ──────────────────────────────────────────────────────────────────────────────
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive CE local storage
  await StorageService.initialize();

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
