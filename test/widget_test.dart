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

Color buttonColor(WidgetTester tester) {
  final finder = find.descendant(
    of: find.byType(DefaultKeyButton),
    matching: find.byType(ColoredBox),
  );

  return tester.widget<ColoredBox>(finder).color;
}

Widget buildFeedbackButton(int digit) {
  return buildTestApp(
    DefaultKeyButton(
      digit: digit,
      onTap: () {},
      enableVisualTapFeedback: true,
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

  testWidgets('visual feedback is disabled by default', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        DefaultKeyButton(digit: 7, onTap: () {}),
      ),
    );

    await tester.tap(find.byType(DefaultKeyButton));
    await tester.pump();

    expect(buttonColor(tester), const Color(0x00000000));
  });

  testWidgets('shows temporary visual feedback', (tester) async {
    await tester.pumpWidget(
      buildTestApp(DefaultKeyButton(
        digit: 7,
        onTap: () {},
        enableVisualTapFeedback: true,
      )),
    );

    await tester.tap(find.byType(DefaultKeyButton));
    await tester.pump();
    expect(buttonColor(tester), const Color(0x14111827));

    await tester.pump(const Duration(milliseconds: 120));
    expect(buttonColor(tester), const Color(0x00000000));
  });

  testWidgets('disabled button has no feedback', (tester) async {
    await tester.pumpWidget(
      buildTestApp(const DefaultKeyButton(
        digit: 7,
        onTap: null,
        enableVisualTapFeedback: true,
      )),
    );

    await tester.tap(find.byType(DefaultKeyButton));
    await tester.pump();

    expect(buttonColor(tester), const Color(0x00000000));
  });

  testWidgets('digit replacement resets feedback', (tester) async {
    await tester.pumpWidget(buildFeedbackButton(7));

    await tester.tap(find.byType(DefaultKeyButton));
    await tester.pump();

    expect(buttonColor(tester), const Color(0x14111827));

    await tester.pumpWidget(buildFeedbackButton(3));

    expect(find.text('3'), findsOneWidget);
    expect(buttonColor(tester), const Color(0x00000000));
  });

  testWidgets('disposal cancels feedback timer', (tester) async {
    await tester.pumpWidget(buildFeedbackButton(7));

    await tester.tap(find.byType(DefaultKeyButton));
    await tester.pump();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 200));

    expect(tester.takeException(), isNull);
  });
}
