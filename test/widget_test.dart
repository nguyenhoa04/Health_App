// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ui_healthapp/app/app.dart';

void main() {
  testWidgets('Splash screen shows Healthcare branding', (tester) async {
    await tester.pumpWidget(const HealthcareApp());

    expect(find.text('Healthcare'), findsOneWidget);
    expect(find.text('Medical app'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Let the delayed navigation timer fire so tests don't end with pending timers.
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
  });
}
