import 'package:flutter_test/flutter_test.dart';

Future<void> enterPin(
  WidgetTester tester,
  String pin,
) async {
  for (final digit in pin.split('')) {
    final finder = find.text(digit);

    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }
}
