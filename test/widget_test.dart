import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secure_scramble_keypad/src/widgets/default_key_button.dart';

Widget buildTestApp(Widget child) {
  return WidgetsApp(
    color: const Color(0xFFFFFFFF),
    builder: (context, _) => Center(
      child: SizedBox(
        width: 80,
        height: 80,
        child: child,
      ),
    ),
  );
}

void main() {
  testWidgets('renders digit without Material', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        const DefaultKeyButton(digit: 7, onTap: null),
      ),
    );

    expect(find.text('7'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('uses explicit digit typography', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        const DefaultKeyButton(digit: 7, onTap: null),
      ),
    );

    final text = tester.widget<Text>(find.text('7'));

    expect(text.style?.decoration, TextDecoration.none);
    expect(text.style?.fontSize, 22);
    expect(text.style?.fontWeight, FontWeight.w500);
    expect(text.style?.color, const Color(0xFF111827));
  });

  testWidgets('invokes callback when tapped', (tester) async {
    var taps = 0;

    await tester.pumpWidget(
      buildTestApp(
        DefaultKeyButton(digit: 7, onTap: () => taps++),
      ),
    );

    await tester.tap(find.byType(DefaultKeyButton));
    await tester.pump();

    expect(taps, 1);
  });

  testWidgets('supports disabled digit buttons', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        const DefaultKeyButton(digit: 7, onTap: null),
      ),
    );

    final detector = tester.widget<GestureDetector>(
      find.byType(GestureDetector),
    );

    expect(detector.onTap, isNull);
  });

  testWidgets('masks digit semantics by default', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        const DefaultKeyButton(digit: 7, onTap: null),
      ),
    );

    expect(find.bySemanticsLabel('Keypad key'), findsOneWidget);
    expect(find.bySemanticsLabel('7'), findsNothing);
  });

  testWidgets('supports unmasked semantics', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        const DefaultKeyButton(
          digit: 7,
          onTap: null,
          maskSemantics: false,
        ),
      ),
    );

    expect(find.bySemanticsLabel('7'), findsOneWidget);
  });
}
