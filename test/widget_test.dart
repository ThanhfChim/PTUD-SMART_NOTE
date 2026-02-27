// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  testWidgets('Smart note app renders home screen', (WidgetTester tester) async {
    await tester.pumpWidget(const SmartNoteApp());
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('Smart Note - ['), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
  });
}
