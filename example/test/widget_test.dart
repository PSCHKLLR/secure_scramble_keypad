// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:secure_scramble_keypad_example/main.dart';

void main() {
  testWidgets('Shows the three controls and an empty log on launch',
      (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that the three controls are on screen.
    expect(
        find.widgetWithText(ElevatedButton, 'Start listening'), findsOneWidget);
    expect(
        find.widgetWithText(ElevatedButton, 'Query capture'), findsOneWidget);
    expect(
        find.widgetWithText(ElevatedButton, 'Stop listening'), findsOneWidget);

    // Verify that the log starts empty.
    expect(find.text('No log entries yet'), findsOneWidget);
  });
}
