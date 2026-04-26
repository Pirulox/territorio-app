import 'package:flutter_test/flutter_test.dart';

import 'package:territorio_app/app/app.dart';

void main() {
  testWidgets('Home screen displays brand name and CTA', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TerritorioApp());

    // Allow entrance animations to complete.
    await tester.pumpAndSettle();

    // Brand name is visible.
    expect(find.text('Territorio'), findsOneWidget);

    // Tagline is visible.
    expect(
      find.text('Run. Conquer. Own your territory.'),
      findsOneWidget,
    );

    // CTA button is visible.
    expect(find.text('Start Running'), findsOneWidget);
  });
}
