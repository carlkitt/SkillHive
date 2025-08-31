// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:skillhive/main.dart';
import 'test_helpers.dart';

void main() {
  testWidgets('Counter increments smoke test', (WidgetTester tester) async {
    await ensureDotenv();
    installTestHttpOverrides();
    // Build our app and trigger a frame. Provide the required initialRoute.
    await tester.pumpWidget(SkillHiveApp(initialRoute: '/login'));
    // Allow animations/async work to settle
    await tester.pumpAndSettle();

    // Login screen should show two input fields (username & password)
    expect(find.byType(TextField), findsNWidgets(2));
  });
}
