import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:territorio_app/app/app.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    // Initialize Hive for testing in a temporary directory
    tempDir = Directory.systemTemp.createTempSync('territorio_test_');
    Hive.init(tempDir.path);
    await Hive.openBox<String>('run_sessions');
    await Hive.openBox<String>('territory_zones');
    await Hive.openBox<String>('user_stats');
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  testWidgets('Redirects to Register screen when no profile is saved', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TerritorioApp());
    await tester.pumpAndSettle();

    // Verify it redirected to Register screen by checking title
    expect(find.text('CREAR CUENTA'), findsOneWidget);
  });

  testWidgets('Home screen displays claimed territory and start run CTA', (
    WidgetTester tester,
  ) async {
    // Write profile to Hive before pumping widget to simulate a registered user
    final statsBox = Hive.box<String>('user_stats');
    await statsBox.put(
      'profile',
      '{"name": "Test Runner", "email": "test@example.com", "password": "hash", "age": 25, "isRegistered": true}',
    );

    await tester.pumpWidget(const TerritorioApp());
    await tester.pumpAndSettle();

    // Claimed territory title is visible.
    expect(find.text('TERRITORIO RECLAMADO'), findsOneWidget);

    // CTA button is visible.
    expect(find.text('COMENZAR CARRERA'), findsOneWidget);
  });
}
