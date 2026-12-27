import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';
import 'package:secure_scramble_keypad/src/widgets/default_key_button.dart';

class FakeProtectionPlatform extends SecureScrambleKeypadPlatform {
  final calls = <String>[];
  Completer<void>? enableGate;
  bool captured = false;
  int captureQueries = 0;
  Completer<bool>? captureGate;
  var captureEvents = StreamController<bool>.broadcast();

  @override
  Future<void> enableScreenProtection() async {
    calls.add('enable');
    await enableGate?.future;
  }

  @override
  Future<void> disableScreenProtection() async {
    calls.add('disable');
  }

  @override
  Future<bool> isScreenCaptured() async {
    captureQueries++;

    final gate = captureGate;

    if (gate != null) return gate.future;

    return captured;
  }

  @override
  Stream<bool> get onScreenCaptureChanged {
    return captureEvents.stream;
  }
}

FakeProtectionPlatform installFakePlatform() {
  final original = SecureScrambleKeypadPlatform.instance;
  final fake = FakeProtectionPlatform();
  addTearDown(() async {
    if (!fake.captureEvents.isClosed) {
      await fake.captureEvents.close();
    }
  });

  SecureScrambleKeypadPlatform.instance = fake;

  addTearDown(() {
    SecureScrambleKeypadPlatform.instance = original;
  });

  return fake;
}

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

Widget buildKeypadApp(
  KeypadController controller, {
  FutureOr<void> Function(String)? onCompleted,
  WidgetBuilder? screenCapturedBuilder,
  KeypadKeyBuilder? keyBuilder,
  KeypadBackspaceBuilder? backspaceBuilder,
  WidgetBuilder? leftActionBuilder,
  bool scrambleAfterEveryTap = false,
  bool enableHaptics = true,
  bool enablePlatformSecurity = false,
  KeypadLifecycleClearPolicy lifecycleClearPolicy =
      KeypadLifecycleClearPolicy.onBackground,
}) {
  return WidgetsApp(
    color: const Color(0xFFFFFFFF),
    builder: (context, _) => Center(
      child: SizedBox(
        width: 316,
        child: SecureScrambleKeypad(
          controller: controller,
          onCompleted: onCompleted,
          scrambleAfterEveryTap: scrambleAfterEveryTap,
          enableHaptics: enableHaptics,
          lifecycleClearPolicy: lifecycleClearPolicy,
          enablePlatformSecurity: enablePlatformSecurity,
          screenCapturedBuilder: screenCapturedBuilder,
          keyBuilder: keyBuilder,
          backspaceBuilder: backspaceBuilder,
          leftActionBuilder: leftActionBuilder,
        ),
      ),
    ),
  );
}

Widget buildCustomKey(
  BuildContext context,
  int digit,
  VoidCallback onTap,
  bool isLocked,
) {
  return GestureDetector(
    key: ValueKey('custom-$digit'),
    behavior: HitTestBehavior.opaque,
    onTap: isLocked ? null : onTap,
    child: Center(child: Text('Digit $digit')),
  );
}

Widget buildCustomBackspace(
  BuildContext context,
  VoidCallback? onTap,
) {
  return GestureDetector(
    key: const ValueKey('custom-backspace'),
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: const Center(
      child: Text('Delete'),
    ),
  );
}

List<Object?> recordHaptics({bool fail = false}) {
  final calls = <Object?>[];

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  messenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        calls.add(call.arguments);

        if (fail) {
          throw PlatformException(code: 'unavailable');
        }
      }

      return null;
    },
  );

  addTearDown(() {
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
  });

  return calls;
}

void main() {
  for (final direction in TextDirection.values) {
    for (final height in [240.0, 460.0]) {
      for (final wrapped in [false, true]) {
        testWidgets(
            'grid reachability $direction height $height wrapped $wrapped',
            (tester) async {
          final controller = KeypadController(pinLength: 6);
          addTearDown(controller.dispose);
          final keypad = SecureScrambleKeypad(
            controller: controller,
            onCompleted: (_) {},
            enableHaptics: false,
            enablePlatformSecurity: false,
          );
          await tester.pumpWidget(WidgetsApp(
            color: const Color(0xFFFFFFFF),
            builder: (_, __) => Directionality(
              textDirection: direction,
              child: Center(
                  child: SizedBox(
                width: 320,
                height: height,
                child: wrapped ? SingleChildScrollView(child: keypad) : keypad,
              )),
            ),
          ));
          final positions = tester
              .stateList<ScrollableState>(find.byType(Scrollable))
              .map((s) => s.position)
              .toList();
          expect(positions, hasLength(wrapped ? 2 : 1));
          final layout = controller.value.layout;
          Finder key(int index) => find.text('${layout[index]}');
          expect(tester.getSize(find.byType(DefaultKeyButton).first).height,
              closeTo(304 / 3, 0.01));
          for (final index in [0, 3, 6, 9]) {
            if (index == 6) {
              await tester.drag(key(3), const Offset(0, -200));
              await tester.pumpAndSettle();
              expect(positions.first.pixels,
                  height == 240 ? greaterThan(0) : equals(0));
              if (wrapped) expect(positions.last.pixels, 0);
              expect(controller.value.enteredLength, 2);
            }
            for (var i = index; i < index + 3 && i < 10; i++) {
              expect(key(i).hitTestable(), findsOneWidget);
            }
            await tester.tap(key(index));
            await tester.pump();
            expect(controller.value.enteredLength, index ~/ 3 + 1);
          }
          await tester.tap(find.text('⌫'));
          await tester.pump();
          expect(controller.value.enteredLength, 3);
        });
      }
    }
  }

  Widget keyboardHost(KeypadController controller, TextDirection direction,
      ValueChanged<String> submit) {
    return WidgetsApp(
      color: const Color(0xFFFFFFFF),
      // A route normally establishes the initial focus scope.
      builder: (_, __) => FocusScope(
        autofocus: true,
        child: Directionality(
          textDirection: direction,
          child: Center(
            child: SizedBox(
              width: 320,
              child: SecureScrambleKeypad(
                controller: controller,
                onCompleted: submit,
                enableHaptics: false,
                enablePlatformSecurity: false,
              ),
            ),
          ),
        ),
      ),
    );
  }

  for (final direction in TextDirection.values) {
    testWidgets('keyboard traversal and activation in $direction',
        (tester) async {
      final controller = KeypadController(pinLength: 3);
      addTearDown(controller.dispose);
      String? submitted;
      await tester.pumpWidget(
          keyboardHost(controller, direction, (pin) => submitted = pin));
      await tester.pumpAndSettle();
      final layout = controller.value.layout;
      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
      }

      void focused(String label) {
        final finder = find.text(label);
        expect(Focus.maybeOf(tester.element(finder))?.hasPrimaryFocus, isTrue,
            reason: label);
        expect(
            find.ancestor(
                of: finder,
                matching: find.byWidgetPredicate((widget) =>
                    widget is DecoratedBox &&
                    widget.position == DecorationPosition.foreground &&
                    widget.decoration is BoxDecoration &&
                    (widget.decoration as BoxDecoration).border != null)),
            findsOneWidget);
      }

      for (final digit in layout) {
        await press(LogicalKeyboardKey.tab);
        focused('$digit');
      }
      // Empty Backspace is disabled, so traversal wraps to the first key.
      await press(LogicalKeyboardKey.tab);
      focused('${layout.first}');
      await press(LogicalKeyboardKey.digit2);
      expect(controller.value.enteredLength, 0);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(controller.value.enteredLength, 1);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await press(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      focused('⌫');
      await press(LogicalKeyboardKey.space);
      expect(controller.value.enteredLength, 0);
      await press(LogicalKeyboardKey.tab);
      focused('${layout.first}');
      await press(LogicalKeyboardKey.enter);
      await press(LogicalKeyboardKey.tab);
      await press(LogicalKeyboardKey.space);
      await press(LogicalKeyboardKey.enter);
      expect(submitted, '${layout[0]}${layout[1]}${layout[1]}');
    });
  }

  testWidgets('keyboard drops replaced cells and skips locked controls',
      (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);
    await tester
        .pumpWidget(keyboardHost(controller, TextDirection.ltr, (_) {}));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    final first = controller.value.layout.first;
    expect(Focus.maybeOf(tester.element(find.text('$first')))?.hasPrimaryFocus,
        isTrue);
    controller.reshuffle();
    await tester.pumpAndSettle();
    final same = first == controller.value.layout.first;
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(controller.value.enteredLength, same ? 1 : 0);
    controller.lock();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(controller.value.enteredLength, same ? 1 : 0);
    expect(FocusManager.instance.primaryFocus, isA<FocusScopeNode>());
  });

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

  testWidgets('renders all ten keypad digits', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(controller));

    expect(find.byType(DefaultKeyButton), findsNWidgets(10));

    for (var digit = 0; digit <= 9; digit++) {
      expect(find.text('$digit'), findsOneWidget);
    }
  });

  testWidgets('renders digits in controller order', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(controller));

    final buttons = tester.widgetList<DefaultKeyButton>(
      find.byType(DefaultKeyButton),
    );

    expect(
      buttons.map((button) => button.digit),
      orderedEquals(controller.value.layout),
    );
  });

  testWidgets('places last digit in bottom center', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(controller));

    final layout = controller.value.layout;
    final topCenter = tester.getCenter(find.text('${layout[1]}'));
    final bottomCenter = tester.getCenter(find.text('${layout.last}'));

    expect(bottomCenter.dx, closeTo(topCenter.dx, 0.01));
    expect(bottomCenter.dy - topCenter.dy, closeTo(324, 0.01));
  });

  testWidgets('updates grid after reshuffling', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(controller));

    controller.reshuffle();
    await tester.pump();

    final buttons = tester.widgetList<DefaultKeyButton>(
      find.byType(DefaultKeyButton),
    );

    expect(buttons.map((b) => b.digit), orderedEquals(controller.value.layout));
  });

  testWidgets('hides keypad during capture', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(controller));

    controller.handleScreenCaptureChanged(true);
    await tester.pump();

    expect(find.byType(DefaultKeyButton), findsNothing);
    expect(find.bySemanticsLabel('Backspace'), findsNothing);
    expect(find.bySemanticsLabel('Keypad key'), findsNothing);

    expect(
      find.text('Screen capture detected. Keypad hidden for your security.'),
      findsOneWidget,
    );

    controller.handleScreenCaptureChanged(false);
    await tester.pump();

    expect(
      find.text('Screen capture detected. Keypad hidden for your security.'),
      findsNothing,
    );

    expect(find.byType(DefaultKeyButton), findsNWidgets(10));
  });

  testWidgets('digit tap updates entered length', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildKeypadApp(controller, onCompleted: (_) {}),
    );

    await tester.tap(find.text('7'));
    await tester.pump();

    expect(controller.value.enteredLength, 1);
  });

  testWidgets('submits digits in tapped order', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    String? submittedPin;

    await tester.pumpWidget(
      buildKeypadApp(controller, onCompleted: (pin) => submittedPin = pin),
    );

    for (final digit in ['0', '4', '8', '2']) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }

    expect(submittedPin, '0482');
    expect(controller.value.enteredLength, 0);
    expect(controller.value.isLocked, isFalse);
  });

  testWidgets('locked keypad rejects digit taps', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.lock();

    await tester.pumpWidget(
      buildKeypadApp(controller, onCompleted: (_) {}),
    );

    await tester.tap(find.text('7'));
    await tester.pump();

    expect(controller.value.enteredLength, 0);
  });

  testWidgets('keypad without callback rejects input', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(controller));

    await tester.tap(find.text('7'));
    await tester.pump();

    expect(controller.value.enteredLength, 0);
  });

  testWidgets('blocks taps during authentication', (tester) async {
    final controller = KeypadController(pinLength: 1);
    addTearDown(controller.dispose);

    final completer = Completer<void>();
    var submissions = 0;

    await tester.pumpWidget(
      buildKeypadApp(controller, onCompleted: (_) async {
        submissions++;
        await completer.future;
      }),
    );

    await tester.tap(find.text('7'));
    await tester.pump();

    expect(controller.value.isLocked, isTrue);

    await tester.tap(find.text('3'));
    await tester.pump();

    expect(submissions, 1);

    completer.complete();
    await tester.pump();

    expect(controller.value.isLocked, isFalse);
  });

  testWidgets('handles authentication exceptions', (tester) async {
    final controller = KeypadController(pinLength: 1);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildKeypadApp(controller, onCompleted: (_) async {
        throw Exception('Network unavailable');
      }),
    );

    await tester.tap(find.text('7'));
    await tester.pumpAndSettle();

    expect(controller.value.errorMessage, 'Unable to verify PIN');
    expect(controller.value.enteredLength, 0);
    expect(controller.value.isLocked, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('clears partial PIN when keypad is removed', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildKeypadApp(controller, onCompleted: (_) {}),
    );

    await tester.tap(find.text('7'));
    await tester.pump();
    expect(controller.value.enteredLength, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    expect(controller.value.enteredLength, 0);
  });

  testWidgets('clears PIN when controller changes', (tester) async {
    final first = KeypadController(pinLength: 4);
    final second = KeypadController(pinLength: 4);
    addTearDown(first.dispose);
    addTearDown(second.dispose);

    void submit(String pin) {}

    await tester.pumpWidget(buildKeypadApp(first, onCompleted: submit));
    await tester.tap(find.text('7'));
    await tester.pump();

    await tester.pumpWidget(buildKeypadApp(second, onCompleted: submit));

    expect(first.value.enteredLength, 0);
    expect(second.value.enteredLength, 0);
  });

  testWidgets('clears PIN when callback changes', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    void first(String pin) {}
    void second(String pin) {}

    await tester.pumpWidget(buildKeypadApp(controller, onCompleted: first));
    await tester.tap(find.text('7'));
    await tester.pump();

    await tester.pumpWidget(buildKeypadApp(controller, onCompleted: second));

    expect(controller.value.enteredLength, 0);
  });

  testWidgets('preserves PIN during normal rebuild', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    void submit(String pin) {}

    await tester.pumpWidget(buildKeypadApp(controller, onCompleted: submit));
    await tester.tap(find.text('7'));
    await tester.pump();

    await tester.pumpWidget(buildKeypadApp(controller, onCompleted: submit));

    expect(controller.value.enteredLength, 1);
  });

  testWidgets('renders accessible backspace button', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildKeypadApp(controller, onCompleted: (_) {}),
    );

    expect(find.text('\u232B'), findsOneWidget);
    expect(find.bySemanticsLabel('Backspace'), findsOneWidget);
  });

  testWidgets('backspace removes one digit', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildKeypadApp(controller, onCompleted: (_) {}),
    );

    await tester.tap(find.text('7'));
    await tester.tap(find.text('3'));
    await tester.pump();

    expect(controller.value.enteredLength, 2);

    await tester.tap(find.text('\u232B'));
    await tester.pump();

    expect(controller.value.enteredLength, 1);
  });

  testWidgets('backspace ignores empty PIN', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildKeypadApp(controller, onCompleted: (_) {}),
    );

    await tester.tap(find.text('\u232B'));
    await tester.pump();

    expect(controller.value.enteredLength, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('locked keypad prevents backspace', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildKeypadApp(controller, onCompleted: (_) {}),
    );

    await tester.tap(find.text('7'));
    await tester.pump();

    controller.lock();
    await tester.pump();

    await tester.tap(find.text('\u232B'));
    await tester.pump();

    expect(controller.value.enteredLength, 1);
  });

  testWidgets('submits corrected PIN after backspace', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    String? submittedPin;

    await tester.pumpWidget(
      buildKeypadApp(
        controller,
        onCompleted: (pin) => submittedPin = pin,
      ),
    );

    for (final key in ['1', '2', '9', '\u232B', '3', '4']) {
      await tester.tap(find.text(key));
      await tester.pump();
    }

    expect(submittedPin, '1234');
    expect(controller.value.enteredLength, 0);
  });

  testWidgets('preserves layout by default', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildKeypadApp(controller, onCompleted: (_) {}),
    );

    final previousLayout = controller.value.layout;

    await tester.tap(find.text('7'));
    await tester.pump();

    expect(controller.value.layout, same(previousLayout));
  });

  testWidgets('reshuffles after every accepted digit', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    String? submittedPin;

    await tester.pumpWidget(
      buildKeypadApp(
        controller,
        scrambleAfterEveryTap: true,
        onCompleted: (pin) => submittedPin = pin,
      ),
    );

    for (final digit in ['0', '4', '8', '2']) {
      final previousLayout = controller.value.layout;

      await tester.tap(find.text(digit));
      await tester.pump();

      expect(controller.value.layout, isNot(same(previousLayout)));

      final buttons = tester.widgetList<DefaultKeyButton>(
        find.byType(DefaultKeyButton),
      );

      expect(
          buttons.map((b) => b.digit), orderedEquals(controller.value.layout));
    }

    expect(submittedPin, '0482');
    expect(controller.value.enteredLength, 0);
    expect(controller.value.isLocked, isFalse);
  });

  testWidgets('preserves PIN when inactive by default', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(controller, onCompleted: (_) {}));
    await tester.tap(find.text('5'));
    await tester.pump();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(controller.value.enteredLength, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('clears PIN when paused by default', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(controller, onCompleted: (_) {}));
    await tester.tap(find.text('5'));
    await tester.pump();

    expect(controller.value.enteredLength, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(controller.value.enteredLength, 0);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('onInactive clears PIN when inactive', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(
      controller,
      onCompleted: (_) {},
      lifecycleClearPolicy: KeypadLifecycleClearPolicy.onInactive,
    ));

    await tester.tap(find.text('5'));
    await tester.pump();
    expect(controller.value.enteredLength, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(controller.value.enteredLength, 0);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('none preserves PIN when paused', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(
      controller,
      onCompleted: (_) {},
      lifecycleClearPolicy: KeypadLifecycleClearPolicy.none,
    ));

    await tester.tap(find.text('5'));
    await tester.pump();
    expect(controller.value.enteredLength, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(controller.value.enteredLength, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('stops observing lifecycle after disposal', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(controller, onCompleted: (_) {}));
    await tester.pumpWidget(const SizedBox.shrink());

    await controller.addDigit(5);
    expect(controller.value.enteredLength, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(controller.value.enteredLength, 1);
    expect(tester.takeException(), isNull);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  test('defaults to background lifecycle clearing', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    final keypad = SecureScrambleKeypad(controller: controller);

    expect(
      keypad.lifecycleClearPolicy,
      KeypadLifecycleClearPolicy.onBackground,
    );
  });

  testWidgets('balances native protection across rebuilds', (tester) async {
    final platform = installFakePlatform();

    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    void onCompleted(String pin) {}

    await tester.pumpWidget(
      buildKeypadApp(
        controller,
        onCompleted: onCompleted,
        enablePlatformSecurity: true,
      ),
    );

    expect(platform.calls, ['enable']);

    await tester.pumpWidget(
      buildKeypadApp(
        controller,
        onCompleted: onCompleted,
        enablePlatformSecurity: true,
      ),
    );

    expect(platform.calls, ['enable']);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    expect(platform.calls, ['enable', 'disable']);
  });

  testWidgets('balances protection across two keypads', (tester) async {
    final platform = installFakePlatform();

    final first = KeypadController(pinLength: 4);
    final second = KeypadController(pinLength: 4);

    addTearDown(first.dispose);
    addTearDown(second.dispose);

    Widget buildPair(bool showSecond) {
      return WidgetsApp(
        color: const Color(0xFFFFFFFF),
        builder: (context, _) => Row(
          children: [
            SizedBox(
                width: 316, child: SecureScrambleKeypad(controller: first)),
            if (showSecond)
              SizedBox(
                  width: 316, child: SecureScrambleKeypad(controller: second)),
          ],
        ),
      );
    }

    await tester.pumpWidget(buildPair(true));
    expect(platform.calls, ['enable', 'enable']);

    await tester.pumpWidget(buildPair(false));
    await tester.pump();
    expect(platform.calls, ['enable', 'enable', 'disable']);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    expect(platform.calls, ['enable', 'enable', 'disable', 'disable']);
  });

  testWidgets('updates native protection when configured', (tester) async {
    final platform = installFakePlatform();
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    Widget build(bool enabled) => buildKeypadApp(
          controller,
          enablePlatformSecurity: enabled,
        );

    await tester.pumpWidget(build(false));
    expect(platform.calls, isEmpty);

    await tester.pumpWidget(build(true));
    await tester.pump();
    expect(platform.calls, ['enable']);
    expect(find.byType(DefaultKeyButton), findsNWidgets(10));

    await tester.pumpWidget(build(false));
    await tester.pump();
    expect(platform.calls, ['enable', 'disable']);

    await tester.pumpWidget(const SizedBox.shrink());
    expect(platform.calls, ['enable', 'disable']);
  });

  testWidgets('releases protection after delayed enable', (tester) async {
    final platform = installFakePlatform();
    platform.enableGate = Completer<void>();

    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildKeypadApp(controller, enablePlatformSecurity: true),
    );

    expect(platform.calls, ['enable']);
    expect(find.byType(DefaultKeyButton), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());

    platform.enableGate!.complete();
    await tester.pump();

    expect(platform.calls, ['enable', 'disable']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('detects active capture on mount', (tester) async {
    final platform = installFakePlatform();
    platform.captured = true;

    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await controller.addDigit(5);
    expect(controller.value.enteredLength, 1);

    await tester.pumpWidget(
      buildKeypadApp(controller, enablePlatformSecurity: true),
    );

    await tester.pumpAndSettle();

    expect(platform.captureQueries, 1);
    expect(controller.value.isScreenCaptured, isTrue);
    expect(controller.value.isLocked, isTrue);
    expect(controller.value.enteredLength, 0);
    expect(find.byType(DefaultKeyButton), findsNothing);
    expect(
      find.text('Screen capture detected. Keypad hidden for your security.'),
      findsOneWidget,
    );
  });

  testWidgets('hides keypad until capture query completes', (tester) async {
    final platform = installFakePlatform();
    platform.captureGate = Completer<bool>();

    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildKeypadApp(controller, enablePlatformSecurity: true),
    );

    await tester.pump();
    expect(platform.captureQueries, 1);
    expect(find.byType(DefaultKeyButton), findsNothing);

    expect(
      find.text('Screen capture detected. Keypad hidden for your security.'),
      findsNothing,
    );
    platform.captureGate!.complete(false);
    await tester.pumpAndSettle();

    expect(controller.value.isScreenCaptured, isFalse);
    expect(find.byType(DefaultKeyButton), findsNWidgets(10));
  });

  testWidgets('ignores capture query after disposal', (tester) async {
    final platform = installFakePlatform();
    platform.captureGate = Completer<bool>();

    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildKeypadApp(controller, enablePlatformSecurity: true),
    );

    await tester.pump();
    expect(platform.captureQueries, 1);

    await tester.pumpWidget(const SizedBox.shrink());

    expect(platform.calls, ['enable', 'disable']);

    platform.captureGate!.complete(true);
    await tester.pump();

    expect(controller.value.isScreenCaptured, isFalse);
    expect(controller.value.isLocked, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ignores stale capture query after replacement', (tester) async {
    final platform = installFakePlatform();
    final pending = Completer<bool>();
    platform.captureGate = pending;

    final first = KeypadController(pinLength: 4);
    final second = KeypadController(pinLength: 4);

    addTearDown(first.dispose);
    addTearDown(second.dispose);

    await tester.pumpWidget(
      buildKeypadApp(first, enablePlatformSecurity: true),
    );
    await tester.pump();

    platform.captureGate = null;
    platform.captured = false;

    await tester.pumpWidget(
      buildKeypadApp(second, enablePlatformSecurity: true),
    );
    await tester.pumpAndSettle();

    expect(platform.captureQueries, 2);
    expect(platform.calls, ['enable']);

    pending.complete(true);
    await tester.pumpAndSettle();

    expect(first.value.isScreenCaptured, isFalse);
    expect(second.value.isScreenCaptured, isFalse);
    expect(find.byType(DefaultKeyButton), findsNWidgets(10));
  });

  testWidgets('responds to live capture changes', (tester) async {
    final platform = installFakePlatform();
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(
      controller,
      enablePlatformSecurity: true,
      onCompleted: (_) {},
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('5'));
    await tester.pump();
    expect(controller.value.enteredLength, 1);

    platform.captureEvents.add(true);
    await tester.pumpAndSettle();

    expect(controller.value.isScreenCaptured, isTrue);
    expect(controller.value.isLocked, isTrue);
    expect(controller.value.enteredLength, 0);
    expect(find.byType(DefaultKeyButton), findsNothing);

    platform.captureEvents.add(false);
    await tester.pumpAndSettle();

    expect(controller.value.isScreenCaptured, isFalse);
    expect(controller.value.isLocked, isFalse);
    expect(controller.value.enteredLength, 0);
    expect(find.byType(DefaultKeyButton), findsNWidgets(10));
  });

  testWidgets('cancels capture listener on disposal', (tester) async {
    final platform = installFakePlatform();
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildKeypadApp(controller, enablePlatformSecurity: true),
    );
    await tester.pumpAndSettle();

    expect(platform.captureEvents.hasListener, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();

    expect(platform.captureEvents.hasListener, isFalse);

    platform.captureEvents.add(true);
    await tester.pump();

    expect(controller.value.isScreenCaptured, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('live capture overrides outdated negative query', (tester) async {
    final platform = installFakePlatform();
    platform.captureGate = Completer<bool>();

    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildKeypadApp(controller, enablePlatformSecurity: true),
    );
    await tester.pump();

    expect(platform.captureQueries, 1);

    platform.captureEvents.add(true);
    await tester.pump();

    expect(controller.value.isScreenCaptured, isTrue);

    platform.captureGate!.complete(false);
    await tester.pumpAndSettle();

    expect(controller.value.isScreenCaptured, isTrue);
    expect(controller.value.isLocked, isTrue);
    expect(find.byType(DefaultKeyButton), findsNothing);
  });

  testWidgets('resubscribes after protection is re-enabled', (tester) async {
    final platform = installFakePlatform();
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    Widget build(bool enabled) => buildKeypadApp(
          controller,
          enablePlatformSecurity: enabled,
        );

    await tester.pumpWidget(build(true));
    await tester.pumpAndSettle();
    expect(platform.captureEvents.hasListener, isTrue);

    await tester.pumpWidget(build(false));
    await tester.pumpAndSettle();
    expect(platform.captureEvents.hasListener, isFalse);

    await tester.pumpWidget(build(true));
    await tester.pumpAndSettle();
    expect(platform.captureEvents.hasListener, isTrue);

    platform.captureEvents.add(true);
    await tester.pumpAndSettle();

    expect(controller.value.isScreenCaptured, isTrue);
  });

  testWidgets('hides keypad when capture monitoring fails', (tester) async {
    final platform = installFakePlatform();
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildKeypadApp(controller, enablePlatformSecurity: true),
    );
    await tester.pumpAndSettle();

    await controller.addDigit(5);
    expect(controller.value.enteredLength, 1);

    platform.captureEvents.addError(StateError('Capture unavailable'));
    await tester.pump();

    expect(tester.takeException(), isA<StateError>());

    await tester.pumpAndSettle();

    expect(controller.value.enteredLength, 0);
    expect(find.byType(DefaultKeyButton), findsNothing);
  });

  testWidgets('clears PIN when capture stream ends', (tester) async {
    final platform = installFakePlatform();
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(
      controller,
      enablePlatformSecurity: true,
      onCompleted: (_) {},
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('5'));
    await tester.pump();

    expect(controller.value.enteredLength, 1);

    unawaited(platform.captureEvents.close());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isA<StateError>());
    expect(controller.value.enteredLength, 0);
    expect(find.byType(DefaultKeyButton), findsNothing);
  });

  testWidgets('rejects stale taps after monitoring fails', (tester) async {
    final platform = installFakePlatform();
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(
      controller,
      enablePlatformSecurity: true,
      onCompleted: (_) {},
    ));
    await tester.pumpAndSettle();

    final button = tester.widget<DefaultKeyButton>(
      find.byType(DefaultKeyButton).first,
    );

    final staleTap = button.onTap!;

    platform.captureEvents.addError(StateError('Unavailable'));
    await tester.pump();

    expect(tester.takeException(), isA<StateError>());
    await tester.pumpAndSettle();

    expect(find.byType(DefaultKeyButton), findsNothing);

    staleTap();
    await tester.pump();

    expect(controller.value.enteredLength, 0);
  });

  for (final (confirmed, restarted) in [
    (false, false),
    (true, false),
    (false, true),
  ]) {
    testWidgets(
      'late positive, confirmed=$confirmed restarted=$restarted',
      (tester) async {
        final platform = installFakePlatform();
        final first = Completer<bool>();
        platform.captureGate = first;

        final controller = KeypadController(pinLength: 4);
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildKeypadApp(controller, enablePlatformSecurity: true),
        );

        await tester.pump();
        expect(platform.captureQueries, 1);

        platform.captureEvents.add(true);
        await tester.pump();

        expect(controller.value.isScreenCaptured, isTrue);

        platform.captureEvents.add(false);
        await tester.pump();

        expect(controller.value.isScreenCaptured, isFalse);

        final second = Completer<bool>();
        platform.captureGate = second;

        first.complete(true);
        await tester.pump();

        expect(platform.captureQueries, 2);
        expect(find.byType(DefaultKeyButton), findsNothing);

        if (restarted) {
          platform.captureEvents.add(true);
          await tester.pump();
        }

        second.complete(confirmed);
        await tester.pumpAndSettle();

        final blocked = confirmed || restarted;

        expect(controller.value.isScreenCaptured, blocked);
        expect(controller.value.isLocked, blocked);
        expect(platform.captureQueries, 2);

        expect(
          find.byType(DefaultKeyButton),
          findsNWidgets(blocked ? 0 : 10),
        );
      },
    );
  }

  testWidgets('renders custom capture shield', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(
      controller,
      screenCapturedBuilder: (context) {
        return const Text('Custom privacy warning');
      },
    ));

    expect(find.text('Custom privacy warning'), findsNothing);

    controller.handleScreenCaptureChanged(true);
    await tester.pump();

    expect(find.text('Custom privacy warning'), findsOneWidget);
    expect(find.byType(DefaultKeyButton), findsNothing);

    expect(
      find.text('Screen capture detected. Keypad hidden for your security.'),
      findsNothing,
    );

    controller.handleScreenCaptureChanged(false);
    await tester.pump();

    expect(find.text('Custom privacy warning'), findsNothing);
    expect(find.byType(DefaultKeyButton), findsNWidgets(10));
  });

  testWidgets('renders custom digit keys', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(
      controller,
      keyBuilder: buildCustomKey,
    ));

    expect(find.byType(DefaultKeyButton), findsNothing);

    for (final digit in controller.value.layout) {
      expect(find.text('Digit $digit'), findsOneWidget);
    }
  });

  testWidgets('custom keys submit digits in order', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    String? submitted;

    await tester.pumpWidget(buildKeypadApp(
      controller,
      keyBuilder: buildCustomKey,
      onCompleted: (pin) => submitted = pin,
      scrambleAfterEveryTap: true,
    ));

    for (final digit in [0, 4, 8, 2]) {
      await tester.tap(find.byKey(ValueKey('custom-$digit')));
      await tester.pump();
    }

    expect(submitted, '0482');
    expect(controller.value.enteredLength, 0);
  });

  testWidgets('custom keys respect controller lock', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);
    controller.lock();

    await tester.pumpWidget(buildKeypadApp(
      controller,
      keyBuilder: buildCustomKey,
      onCompleted: (_) {},
    ));

    final key = tester.widget<GestureDetector>(
      find.byKey(const ValueKey('custom-5')),
    );

    expect(key.onTap, isNull);
    expect(controller.value.enteredLength, 0);
  });

  testWidgets('custom keys mask digit semantics', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(
      controller,
      keyBuilder: buildCustomKey,
      onCompleted: (_) {},
    ));

    expect(find.bySemanticsLabel('Keypad key'), findsNWidgets(10));
    expect(find.bySemanticsLabel('Digit 5'), findsNothing);
  });

  testWidgets('capture hides custom keys', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(
      controller,
      keyBuilder: buildCustomKey,
    ));

    expect(find.text('Digit 5'), findsOneWidget);

    controller.handleScreenCaptureChanged(true);
    await tester.pump();

    expect(find.text('Digit 5'), findsNothing);
    expect(find.bySemanticsLabel('Keypad key'), findsNothing);
  });

  for (final custom in [false, true]) {
    final variant = custom ? 'custom' : 'default';

    for (final change in ['controller', 'callback', 'round trip']) {
      testWidgets('rejects saved $variant digit tap after $change',
          (tester) async {
        final first = KeypadController(pinLength: 4);
        final second = KeypadController(pinLength: 4);

        addTearDown(first.dispose);
        addTearDown(second.dispose);

        void submit(String pin) {}
        void replacement(String pin) {}

        await tester.pumpWidget(buildKeypadApp(
          first,
          keyBuilder: custom ? buildCustomKey : null,
          onCompleted: submit,
        ));

        final finder = custom
            ? find.byKey(const ValueKey('custom-5'))
            : find.byWidgetPredicate(
                (widget) => widget is DefaultKeyButton && widget.digit == 5,
              );

        final savedTap = custom
            ? tester.widget<GestureDetector>(finder).onTap!
            : tester.widget<DefaultKeyButton>(finder).onTap!;

        await tester.pumpWidget(buildKeypadApp(
          change == 'callback' ? first : second,
          keyBuilder: custom ? buildCustomKey : null,
          onCompleted: change == 'callback' ? replacement : submit,
        ));

        if (change == 'round trip') {
          await tester.pumpWidget(buildKeypadApp(
            first,
            keyBuilder: custom ? buildCustomKey : null,
            onCompleted: submit,
          ));
        }

        savedTap();
        await tester.pump();

        expect(first.value.enteredLength, 0);
        expect(second.value.enteredLength, 0);

        await tester.tap(finder);
        await tester.pump();

        final active = change == 'controller' ? second : first;

        expect(active.value.enteredLength, 1);
      });
    }
  }

  for (final direction in TextDirection.values) {
    for (final custom in [false, true]) {
      testWidgets('localized Backspace $direction custom $custom',
          (tester) async {
        final controller = KeypadController(pinLength: 4);
        addTearDown(controller.dispose);
        final rtl = direction == TextDirection.rtl;
        final label = rtl ? 'حذف' : 'Borrar';
        await tester.pumpWidget(WidgetsApp(
          color: const Color(0xFFFFFFFF),
          builder: (_, __) => Directionality(
            textDirection: direction,
            child: Center(
              child: SizedBox(
                width: 320,
                child: SecureScrambleKeypad(
                  controller: controller,
                  enablePlatformSecurity: false,
                  enableHaptics: false,
                  onCompleted: (_) {},
                  backspaceSemanticsLabel: label,
                  backspaceBuilder: custom ? buildCustomBackspace : null,
                ),
              ),
            ),
          ),
        ));

        void checkButton(bool enabled) {
          final button = find.bySemanticsLabel(label);
          expect(button, findsOneWidget);
          expect(find.bySemanticsLabel('Backspace'), findsNothing);
          expect(find.bySemanticsLabel('Delete'), findsNothing);
          expect(
              tester.getSemantics(button),
              matchesSemantics(
                label: label,
                textDirection: direction,
                isButton: true,
                hasEnabledState: true,
                isEnabled: enabled,
                hasTapAction: enabled,
              ));
        }

        checkButton(false);
        final delete = find.text(custom ? 'Delete' : '⌫');
        final middle = find.text('${controller.value.layout.last}');
        final dx = tester.getCenter(delete).dx - tester.getCenter(middle).dx;
        expect(dx, rtl ? lessThan(0) : greaterThan(0));
        for (final digit in ['1', '2']) {
          await tester.tap(find.text(digit));
          await tester.pump();
        }
        for (final remaining in [1, 0]) {
          checkButton(true);
          tester.semantics.tap(find.semantics.byLabel(label));
          await tester.pump();
          expect(controller.value.enteredLength, remaining);
        }
        checkButton(false);
      });
    }
  }

  testWidgets('renders custom backspace', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(
      controller,
      onCompleted: (_) {},
      backspaceBuilder: buildCustomBackspace,
    ));

    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('\u232B'), findsNothing);
    expect(find.bySemanticsLabel('Backspace'), findsOneWidget);
    expect(find.bySemanticsLabel('Delete'), findsNothing);
  });

  testWidgets('custom backspace corrects PIN', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    String? submitted;

    await tester.pumpWidget(buildKeypadApp(
      controller,
      onCompleted: (pin) => submitted = pin,
      backspaceBuilder: buildCustomBackspace,
    ));

    for (final key in ['1', '2', '9', 'Delete', '3', '4']) {
      await tester.tap(find.text(key));
      await tester.pump();
    }

    expect(submitted, '1234');
    expect(controller.value.enteredLength, 0);
  });

  testWidgets('custom backspace reflects input state', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(
      controller,
      onCompleted: (_) {},
      backspaceBuilder: buildCustomBackspace,
    ));

    final finder = find.byKey(const ValueKey('custom-backspace'));

    GestureDetector button() => tester.widget<GestureDetector>(finder);

    expect(button().onTap, isNull);

    await tester.tap(find.text('7'));
    await tester.pump();

    expect(button().onTap, isNotNull);

    controller.lock();
    await tester.pump();

    expect(button().onTap, isNull);
    expect(controller.value.enteredLength, 1);
  });

  testWidgets('capture hides custom backspace', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(
      controller,
      onCompleted: (_) {},
      backspaceBuilder: buildCustomBackspace,
    ));

    expect(find.text('Delete'), findsOneWidget);

    controller.handleScreenCaptureChanged(true);
    await tester.pump();

    expect(find.text('Delete'), findsNothing);
    expect(find.bySemanticsLabel('Backspace'), findsNothing);

    controller.handleScreenCaptureChanged(false);
    await tester.pump();

    expect(find.text('Delete'), findsOneWidget);
  });

  for (final custom in [false, true]) {
    final variant = custom ? 'custom' : 'default';

    testWidgets('rejects stale $variant backspace', (tester) async {
      final controller = KeypadController(pinLength: 4);
      addTearDown(controller.dispose);

      void first(String pin) {}
      void second(String pin) {}

      final builder = custom ? buildCustomBackspace : null;

      await tester.pumpWidget(buildKeypadApp(
        controller,
        onCompleted: first,
        backspaceBuilder: builder,
      ));

      await tester.tap(find.text('7'));
      await tester.pump();

      final label = custom ? 'Delete' : '\u232B';

      final finder = find
          .ancestor(
            of: find.text(label),
            matching: find.byType(GestureDetector),
          )
          .first;

      final savedTap = tester.widget<GestureDetector>(finder).onTap!;

      await tester.pumpWidget(buildKeypadApp(
        controller,
        onCompleted: second,
        backspaceBuilder: builder,
      ));

      await tester.pump();

      expect(controller.value.enteredLength, 0);

      await tester.tap(find.text('8'));
      await tester.pump();

      savedTap();
      await tester.pump();

      expect(controller.value.enteredLength, 1);

      await tester.tap(find.text(label));
      await tester.pump();

      expect(controller.value.enteredLength, 0);
    });
  }

  testWidgets('places custom action in bottom left', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(
      controller,
      leftActionBuilder: (_) => const Center(
        child: Text('Help'),
      ),
    ));

    expect(find.text('Help'), findsOneWidget);
    expect(find.byType(DefaultKeyButton), findsNWidgets(10));

    final layout = controller.value.layout;

    final action = tester.getCenter(find.text('Help'));
    final topLeft = tester.getCenter(find.text('${layout.first}'));
    final bottomCenter = tester.getCenter(find.text('${layout.last}'));

    expect(action.dx, closeTo(topLeft.dx, 0.01));
    expect(action.dy, closeTo(bottomCenter.dy, 0.01));
    expect(action.dx, lessThan(bottomCenter.dx));
  });

  testWidgets('left action preserves entered PIN', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    var calls = 0;

    await tester.pumpWidget(buildKeypadApp(
      controller,
      onCompleted: (_) {},
      leftActionBuilder: (_) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => calls++,
        child: const Center(child: Text('Help')),
      ),
    ));

    await tester.tap(find.text('7'));
    await tester.pump();

    final layout = controller.value.layout;

    await tester.tap(find.text('Help'));
    await tester.pump();

    expect(calls, 1);
    expect(controller.value.enteredLength, 1);
    expect(controller.value.layout, same(layout));
  });

  testWidgets('capture hides left action', (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(
      controller,
      leftActionBuilder: (_) => const Center(
        child: Text('Help'),
      ),
    ));

    expect(find.text('Help'), findsOneWidget);

    controller.handleScreenCaptureChanged(true);
    await tester.pump();

    expect(find.text('Help'), findsNothing);
    expect(find.bySemanticsLabel('Help'), findsNothing);

    controller.handleScreenCaptureChanged(false);
    await tester.pump();

    expect(find.text('Help'), findsOneWidget);
  });

  testWidgets('delays left action until capture query completes',
      (tester) async {
    final platform = installFakePlatform();
    platform.captureGate = Completer<bool>();

    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    var builds = 0;

    await tester.pumpWidget(buildKeypadApp(
      controller,
      enablePlatformSecurity: true,
      leftActionBuilder: (_) {
        builds++;
        return const Center(child: Text('Help'));
      },
    ));

    await tester.pump();

    expect(platform.captureQueries, 1);
    expect(builds, 0);
    expect(find.text('Help'), findsNothing);

    platform.captureGate!.complete(false);
    await tester.pumpAndSettle();

    expect(builds, greaterThan(0));
    expect(find.text('Help'), findsOneWidget);
  });

  test('haptics are enabled by default', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    final keypad = SecureScrambleKeypad(
      controller: controller,
    );

    expect(keypad.enableHaptics, isTrue);
  });

  for (final custom in [false, true]) {
    final variant = custom ? 'custom' : 'default';

    testWidgets('$variant keys request light impacts', (tester) async {
      final calls = recordHaptics();
      final controller = KeypadController(pinLength: 4);
      addTearDown(controller.dispose);

      await tester.pumpWidget(buildKeypadApp(
        controller,
        onCompleted: (_) {},
        keyBuilder: custom ? buildCustomKey : null,
        backspaceBuilder: custom ? buildCustomBackspace : null,
      ));

      expect(calls, isEmpty);

      final digit = custom ? 'Digit 7' : '7';
      final backspace = custom ? 'Delete' : '\u232B';

      await tester.tap(find.text(digit));
      await tester.pump();

      expect(calls, ['HapticFeedbackType.lightImpact']);

      await tester.tap(find.text(backspace));
      await tester.pump();

      expect(calls, [
        'HapticFeedbackType.lightImpact',
        'HapticFeedbackType.lightImpact',
      ]);

      expect(controller.value.enteredLength, 0);
    });
  }

  testWidgets('disables haptic feedback', (tester) async {
    final calls = recordHaptics();
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(
      controller,
      enableHaptics: false,
      onCompleted: (_) {},
    ));

    await tester.tap(find.text('7'));
    await tester.pump();

    expect(controller.value.enteredLength, 1);

    await tester.tap(find.text('\u232B'));
    await tester.pump();

    expect(controller.value.enteredLength, 0);
    expect(calls, isEmpty);
  });

  testWidgets('rejected input produces no haptics', (tester) async {
    final calls = recordHaptics();
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(
      controller,
      onCompleted: (_) {},
    ));

    await tester.tap(find.text('\u232B'));
    await tester.pump();

    expect(calls, isEmpty);

    final button = tester.widget<DefaultKeyButton>(
      find.byType(DefaultKeyButton).first,
    );

    final savedTap = button.onTap!;

    controller.lock();
    await tester.pump();

    savedTap();
    await tester.pump();

    expect(controller.value.enteredLength, 0);
    expect(calls, isEmpty);
  });

  testWidgets('final digit vibrates before authentication finishes',
      (tester) async {
    final calls = recordHaptics();
    final controller = KeypadController(pinLength: 1);
    final authentication = Completer<void>();

    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(
      controller,
      onCompleted: (_) => authentication.future,
    ));

    await tester.tap(find.text('7'));
    await tester.pump();

    expect(authentication.isCompleted, isFalse);
    expect(controller.value.isLocked, isTrue);
    expect(calls, ['HapticFeedbackType.lightImpact']);

    authentication.complete();
    await tester.pumpAndSettle();

    expect(controller.value.isLocked, isFalse);
    expect(calls, hasLength(1));
  });

  testWidgets('haptic failure does not interrupt PIN entry', (tester) async {
    final calls = recordHaptics(fail: true);
    final controller = KeypadController(pinLength: 2);
    addTearDown(controller.dispose);

    String? submitted;

    await tester.pumpWidget(buildKeypadApp(
      controller,
      onCompleted: (pin) => submitted = pin,
    ));

    for (final digit in ['4', '2']) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }

    expect(calls, hasLength(2));
    expect(submitted, '42');
    expect(controller.value.enteredLength, 0);
    expect(tester.takeException(), isNull);
  });

  for (final scenario in ['pause', 'inactive', 'capture']) {
    testWidgets('rejects saved digit after $scenario clear', (tester) async {
      final calls = recordHaptics();
      final platform = installFakePlatform();

      final controller = KeypadController(pinLength: 4);
      addTearDown(controller.dispose);

      final policy = scenario == 'inactive'
          ? KeypadLifecycleClearPolicy.onInactive
          : KeypadLifecycleClearPolicy.onBackground;

      await tester.pumpWidget(buildKeypadApp(
        controller,
        onCompleted: (_) {},
        keyBuilder: buildCustomKey,
        enablePlatformSecurity: true,
        lifecycleClearPolicy: policy,
      ));

      await tester.pumpAndSettle();

      await tester.tap(find.text('Digit 7'));
      await tester.pump();

      final finder = find.byKey(const ValueKey('custom-5'));

      final savedTap = tester.widget<GestureDetector>(finder).onTap!;

      expect(controller.value.enteredLength, 1);

      if (scenario == 'capture') {
        platform.captureEvents.add(true);
        await tester.pumpAndSettle();

        platform.captureEvents.add(false);
        await tester.pumpAndSettle();
      } else {
        final state = scenario == 'pause'
            ? AppLifecycleState.paused
            : AppLifecycleState.inactive;

        tester.binding.handleAppLifecycleStateChanged(state);
      }

      expect(controller.value.enteredLength, 0);

      calls.clear();
      savedTap();

      if (scenario != 'capture') {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
      }

      await tester.pump();
      expect(controller.value.enteredLength, 0);
      expect(calls, isEmpty);

      await tester.tap(finder);
      await tester.pump();

      expect(controller.value.enteredLength, 1);
      expect(calls, ['HapticFeedbackType.lightImpact']);
    });
  }

  for (final custom in [false, true]) {
    final variant = custom ? 'custom' : 'default';

    for (final scenario in ['pause', 'inactive', 'capture']) {
      testWidgets('rejects saved $variant backspace after $scenario clear',
          (tester) async {
        final calls = recordHaptics();
        final platform = installFakePlatform();

        final controller = KeypadController(pinLength: 4);
        addTearDown(controller.dispose);

        final policy = scenario == 'inactive'
            ? KeypadLifecycleClearPolicy.onInactive
            : KeypadLifecycleClearPolicy.onBackground;

        await tester.pumpWidget(buildKeypadApp(
          controller,
          onCompleted: (_) {},
          enablePlatformSecurity: true,
          lifecycleClearPolicy: policy,
          backspaceBuilder: custom ? buildCustomBackspace : null,
        ));

        await tester.pumpAndSettle();

        await tester.tap(find.text('7'));
        await tester.pump();

        final label = custom ? 'Delete' : '\u232B';

        final finder = find
            .ancestor(
              of: find.text(label),
              matching: find.byType(GestureDetector),
            )
            .first;

        final savedTap = tester.widget<GestureDetector>(finder).onTap!;

        if (scenario == 'capture') {
          platform.captureEvents.add(true);
          await tester.pumpAndSettle();

          platform.captureEvents.add(false);
          await tester.pumpAndSettle();
        } else {
          final state = scenario == 'pause'
              ? AppLifecycleState.paused
              : AppLifecycleState.inactive;

          tester.binding.handleAppLifecycleStateChanged(state);

          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );

          await tester.pump();
        }

        expect(controller.value.enteredLength, 0);

        await tester.tap(find.text('3'));
        await tester.pump();

        expect(controller.value.enteredLength, 1);

        calls.clear();

        savedTap();
        await tester.pump();

        expect(controller.value.enteredLength, 1);
        expect(calls, isEmpty);

        await tester.tap(find.text(label));
        await tester.pump();

        expect(controller.value.enteredLength, 0);
        expect(calls, ['HapticFeedbackType.lightImpact']);
      });
    }
  }

  testWidgets('privacy clear refreshes callbacks with empty PIN',
      (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildKeypadApp(
      controller,
      onCompleted: (_) {},
      keyBuilder: buildCustomKey,
    ));

    final finder = find.byKey(const ValueKey('custom-5'));
    final savedTap = tester.widget<GestureDetector>(finder).onTap!;

    tester.binding.handleAppLifecycleStateChanged(
      AppLifecycleState.paused,
    );

    tester.binding.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    );

    await tester.pump();

    savedTap();
    await tester.pump();

    expect(controller.value.enteredLength, 0);

    await tester.tap(finder);
    await tester.pump();

    expect(controller.value.enteredLength, 1);
  });

  for (final dark in [false, true]) {
    testWidgets('built-in key contrast on ${dark ? "black" : "white"}',
        (tester) async {
      final controller = KeypadController(pinLength: 4);
      addTearDown(controller.dispose);
      final background =
          dark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
      final foreground =
          dark ? const Color(0xFFFFE082) : const Color(0xFF111827);
      await tester.pumpWidget(WidgetsApp(
        color: background,
        builder: (_, __) => ColoredBox(
          color: background,
          child: Center(
              child: SizedBox(
            width: 320,
            child: dark
                ? SecureScrambleKeypad(
                    controller: controller,
                    keyForegroundColor: foreground,
                    onCompleted: (_) {},
                    enableHaptics: false,
                    enablePlatformSecurity: false,
                  )
                : SecureScrambleKeypad(
                    controller: controller,
                    onCompleted: (_) {},
                    enableHaptics: false,
                    enablePlatformSecurity: false,
                  ),
          )),
        ),
      ));
      await tester.tap(find.text('1'));
      await tester.pump();
      for (final label in [
        for (var digit = 0; digit < 10; digit++) '$digit',
        '⌫'
      ]) {
        final color = tester.widget<Text>(find.text(label)).style!.color!;
        final luminance = color.computeLuminance();
        final ratio =
            dark ? (luminance + 0.05) / 0.05 : 1.05 / (luminance + 0.05);
        expect(ratio, greaterThanOrEqualTo(4.5), reason: label);
        expect(color, foreground);
      }
    });
  }
}
