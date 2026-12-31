// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';

import 'package:secure_scramble_keypad_example/main.dart';
import 'package:secure_scramble_keypad_example/screen/capture_diagnostics_screen.dart';

import 'enter_pin.dart';

Future<void> pumpDiagnostics(WidgetTester tester) async {
  await tester.pumpWidget(const MaterialApp(
    home: CaptureDiagnosticsScreen(),
  ));
}

FakeLoginPlatform installFakePlatform() {
  final original = SecureScrambleKeypadPlatform.instance;
  final platform = FakeLoginPlatform();

  SecureScrambleKeypadPlatform.instance = platform;

  addTearDown(() async {
    SecureScrambleKeypadPlatform.instance = original;
    await platform.events.close();
  });

  return platform;
}

Future<FakeLoginPlatform> openTransactionApproval(
  WidgetTester tester,
) async {
  final platform = installFakePlatform();

  await tester.pumpWidget(const MyApp());

  final transaction = find.text('Transaction approval');

  await tester.ensureVisible(transaction);
  await tester.tap(transaction);
  await tester.pumpAndSettle();

  return platform;
}

Future<FakeLoginPlatform> openPinLogin(WidgetTester tester) async {
  final platform = installFakePlatform();

  await tester.pumpWidget(const MyApp());
  await tester.tap(find.text('PIN login'));
  await tester.pumpAndSettle();

  return platform;
}

class FakeLoginPlatform extends SecureScrambleKeypadPlatform {
  Completer<bool>? pending;
  var events = StreamController<bool>.broadcast();

  @override
  Future<void> enableScreenProtection() async {}

  @override
  Future<void> disableScreenProtection() async {}

  @override
  Future<bool> isScreenCaptured() async => pending?.future ?? false;

  @override
  Stream<bool> get onScreenCaptureChanged => events.stream;
}

void main() {
  Future<void> press(WidgetTester tester, String button) async {
    await tester.tap(find.text(button));
    await tester.pumpAndSettle();
  }

  testWidgets('diagnostics starts unknown and keeps a newer stream reading',
      (tester) async {
    final platform = installFakePlatform();
    final query = platform.pending = Completer<bool>();
    await pumpDiagnostics(tester);
    expect(find.text('Capture: unknown'), findsOneWidget);
    expect(find.textContaining('false'), findsNothing);
    await press(tester, 'Start listening');
    expect(find.text('Monitoring: waiting'), findsOneWidget);
    await press(tester, 'Query capture');
    platform.events.add(true);
    await tester.pumpAndSettle();
    query.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('Live: true'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^Stream at \d{4}-\d\d-\d\dT')),
        findsOneWidget);
    expect(find.textContaining('Stream: true'), findsOneWidget);
    expect(find.text('Last observed: false'), findsNothing);
  });

  testWidgets('diagnostics stop invalidates pending errors and allows restart',
      (tester) async {
    final platform = installFakePlatform();
    final cancelled = Completer<void>();
    unawaited(platform.events.close());
    platform.events = StreamController<bool>(onCancel: () => cancelled.future);
    await pumpDiagnostics(tester);
    await press(tester, 'Start listening');
    platform.events.add(false);
    await tester.pumpAndSettle();
    expect(find.text('Live: false'), findsOneWidget);
    final pending = platform.pending = Completer<bool>();
    await press(tester, 'Query capture');
    await press(tester, 'Stop listening');
    expect(platform.events.hasListener, isFalse);
    expect(find.text('Monitoring: stopping'), findsOneWidget);
    expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'Start listening'))
            .onPressed,
        isNull);
    cancelled.complete();
    await tester.pumpAndSettle();
    pending.completeError(StateError('late error'));
    platform.events.add(true);
    await tester.pumpAndSettle();
    expect(find.text('Monitoring: stopped'), findsOneWidget);
    expect(find.text('Last observed: false'), findsOneWidget);
    expect(find.text('Query failed'), findsNothing);
    unawaited(platform.events.close());
    platform.events = StreamController<bool>.broadcast();
    await press(tester, 'Start listening');
    expect(find.text('Last observed: false'), findsOneWidget);
    platform.events.add(true);
    await tester.pumpAndSettle();
    expect(find.text('Live: true'), findsOneWidget);
    expect(find.textContaining('Stream: false'), findsOneWidget);
  });

  testWidgets(
      'diagnostics marks stream failure and completion and can resubscribe',
      (tester) async {
    final platform = installFakePlatform();
    await pumpDiagnostics(tester);
    await press(tester, 'Start listening');
    platform.events.add(true);
    platform.events.addError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(find.text('Monitoring: failed'), findsOneWidget);
    expect(find.text('Last observed: true'), findsOneWidget);
    expect(find.textContaining('Stream error:'), findsOneWidget);
    await press(tester, 'Start listening');
    platform.events.add(false);
    await tester.pumpAndSettle();
    expect(find.text('Live: false'), findsOneWidget);
    await platform.events.close();
    await tester.pumpAndSettle();
    expect(find.text('Monitoring: ended'), findsOneWidget);
    expect(find.text('Last observed: false'), findsOneWidget);
    platform.events = StreamController<bool>.broadcast();
    await press(tester, 'Start listening');
    platform.events.add(true);
    await tester.pumpAndSettle();
    expect(find.text('Live: true'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    expect(platform.events.hasListener, isFalse);
  });

  testWidgets(
      'diagnostics discards out-of-order queries and shows query failure',
      (tester) async {
    final platform = installFakePlatform();
    await pumpDiagnostics(tester);
    final first = platform.pending = Completer<bool>();
    await press(tester, 'Query capture');
    final second = platform.pending = Completer<bool>();
    await press(tester, 'Query capture');
    second.complete(true);
    await tester.pumpAndSettle();
    first.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('Last observed: true'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^Query at \d{4}-\d\d-\d\dT')),
        findsOneWidget);
    final third = platform.pending = Completer<bool>();
    await press(tester, 'Query capture');
    third.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(find.text('Query failed'), findsOneWidget);
    expect(find.text('Last observed: true'), findsOneWidget);
  });

  testWidgets('diagnostics keeps the log reachable in a short viewport',
      (tester) async {
    installFakePlatform();
    await tester.binding.setSurfaceSize(const Size(480, 240));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpDiagnostics(tester);
    await press(tester, 'Query capture');
    expect(tester.takeException(), isNull);
    final entry = find.textContaining('Query: false');
    await tester.scrollUntilVisible(entry, 80);
    await tester.pumpAndSettle();
    expect(entry.hitTestable(), findsOneWidget);
  });

  testWidgets('diagnostics shows three controls and an empty log',
      (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await pumpDiagnostics(tester);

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

  for (final captured in [false, true]) {
    testWidgets('displays capture query result $captured', (tester) async {
      const channel = MethodChannel(
        'secure_scramble_keypad/methods',
      );

      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

      var queries = 0;

      messenger.setMockMethodCallHandler(
        channel,
        (call) async {
          if (call.method == 'isScreenCaptured') {
            queries++;
            return captured;
          }

          throw MissingPluginException();
        },
      );

      addTearDown(() {
        messenger.setMockMethodCallHandler(channel, null);
      });

      await pumpDiagnostics(tester);

      expect(find.text('No log entries yet'), findsOneWidget);

      await tester.tap(find.text('Query capture'));
      await tester.pumpAndSettle();

      expect(queries, 1);

      expect(
        find.text('Last observed: $captured'),
        findsOneWidget,
      );

      expect(
        find.textContaining('Query: $captured'),
        findsOneWidget,
      );

      expect(find.text('No log entries yet'), findsNothing);
    });
  }

  testWidgets('displays capture query failure', (tester) async {
    const channel = MethodChannel(
      'secure_scramble_keypad/methods',
    );

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    messenger.setMockMethodCallHandler(
      channel,
      (call) async {
        throw PlatformException(
          code: 'unavailable',
          message: 'Capture service unavailable',
        );
      },
    );

    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
    });

    await pumpDiagnostics(tester);

    await tester.tap(find.text('Query capture'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Query failed: Capture service unavailable'),
      findsOneWidget,
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('shows example home screen', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Secure Scramble Keypad'), findsOneWidget);
    expect(find.text('Developer tools'), findsOneWidget);
    expect(find.text('Capture diagnostics'), findsOneWidget);

    expect(find.text('Query capture'), findsNothing);
    expect(find.text('Start listening'), findsNothing);
  });

  testWidgets('opens diagnostics and returns home', (tester) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text('Capture diagnostics'));
    await tester.pumpAndSettle();

    expect(find.text('Query capture'), findsOneWidget);
    expect(find.text('Start listening'), findsOneWidget);
    expect(find.text('Stop listening'), findsOneWidget);

    expect(find.byType(MaterialApp), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Developer tools'), findsOneWidget);
    expect(find.text('Query capture'), findsNothing);
  });

  testWidgets('cancelling transaction returns home', (tester) async {
    await openTransactionApproval(tester);

    final cancel = find.text('Cancel');

    await tester.ensureVisible(cancel);
    await tester.pumpAndSettle();
    await tester.tap(cancel);
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Review transaction'), findsNothing);
    expect(find.text('Developer tools'), findsOneWidget);
    expect(find.text('Demo transaction approved'), findsNothing);
  });

  testWidgets('back dismisses transaction without approval', (tester) async {
    await openTransactionApproval(tester);

    expect(find.byType(BottomSheet), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Developer tools'), findsOneWidget);
    expect(find.text('Demo transaction approved'), findsNothing);
  });

  testWidgets('transaction sheet can reopen after cancellation',
      (tester) async {
    await openTransactionApproval(tester);

    final cancel = find.text('Cancel');

    await tester.ensureVisible(cancel);
    await tester.pumpAndSettle();
    await tester.tap(cancel);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Transaction approval'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Review transaction'), findsOneWidget);
    expect(find.text('Demo transaction approved'), findsNothing);
  });

  testWidgets('opens transaction approval sheet', (tester) async {
    await openTransactionApproval(tester);

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Review transaction'), findsOneWidget);
    expect(find.text('RM 250.00'), findsOneWidget);
    expect(find.text('To: Ahmad Ibrahim'), findsOneWidget);
    expect(find.text('Demo transaction'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
  });

  testWidgets('correct PIN approves transaction', (tester) async {
    await openTransactionApproval(tester);

    expect(find.text('Enter PIN to approve'), findsOneWidget);
    expect(find.byType(SecureScrambleKeypad), findsOneWidget);

    await enterPin(tester, '123456');

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Demo transaction approved'), findsOneWidget);
    expect(find.text('Demo login successful'), findsNothing);
  });

  for (final flow in ['PIN login', 'Transaction approval']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('retry message fits in $flow at scale $scale',
          (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        installFakePlatform();
        await tester.pumpWidget(const MyApp());
        final demo = find.text(flow);
        await tester.scrollUntilVisible(demo, 200);
        await tester.pumpAndSettle();
        await tester.tap(demo);
        await tester.pumpAndSettle();

        double gap() =>
            tester.getTopLeft(find.byType(SecureScrambleKeypad)).dy -
            tester.getBottomLeft(find.byIcon(Icons.circle_outlined).first).dy;

        expect(gap(), 48);
        await enterPin(tester, '111111');
        final error = find.text('Incorrect PIN. Please try again.');
        await tester.ensureVisible(error);
        await tester.pumpAndSettle();
        final paragraph = tester.renderObject<RenderBox>(error);
        final needed = paragraph.getMaxIntrinsicHeight(paragraph.size.width);
        expect(paragraph.size.height, greaterThanOrEqualTo(needed));
        expect(gap(), greaterThanOrEqualTo(needed));

        await enterPin(tester, '7');
        expect(error, findsNothing);
        expect(find.byIcon(Icons.circle), findsOneWidget);
        expect(gap(), 48);
      });
    }
  }

  testWidgets('incorrect transaction PIN allows retry', (tester) async {
    await openTransactionApproval(tester);

    await enterPin(tester, '111111');

    expect(find.text('Incorrect PIN. Please try again.'), findsOneWidget);
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Demo transaction approved'), findsNothing);
    expect(find.byIcon(Icons.circle_outlined), findsNWidgets(6));

    await enterPin(tester, '123456');

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Demo transaction approved'), findsOneWidget);
  });

  testWidgets('capture clears transaction PIN', (tester) async {
    final platform = await openTransactionApproval(tester);

    await enterPin(tester, '12');

    expect(find.byIcon(Icons.circle), findsNWidgets(2));

    platform.events.add(true);
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.circle), findsNothing);
    expect(find.text('Demo transaction approved'), findsNothing);
    expect(find.text('7'), findsNothing);

    platform.events.add(false);
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.circle_outlined), findsNWidgets(6));
    expect(find.text('7'), findsOneWidget);

    await enterPin(tester, '3456');

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Demo transaction approved'), findsNothing);
  });

  testWidgets('reopening transaction starts with empty PIN', (tester) async {
    await openTransactionApproval(tester);

    await enterPin(tester, '123');

    expect(find.byIcon(Icons.circle), findsNWidgets(3));

    final cancel = find.text('Cancel');

    await tester.ensureVisible(cancel);
    await tester.pumpAndSettle();
    await tester.tap(cancel);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Transaction approval'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.circle), findsNothing);
    expect(find.byIcon(Icons.circle_outlined), findsNWidgets(6));

    await enterPin(tester, '456');

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Demo transaction approved'), findsNothing);
  });

  testWidgets('opens PIN login screen', (tester) async {
    await openPinLogin(tester);

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Enter your 6-digit PIN'), findsOneWidget);
    expect(find.byType(SecureScrambleKeypad), findsOneWidget);

    for (var digit = 0; digit <= 9; digit++) {
      expect(find.text('$digit'), findsOneWidget);
    }
  });

  testWidgets('PIN indicators follow entry and backspace', (tester) async {
    await openPinLogin(tester);

    await enterPin(tester, '123');

    expect(find.byIcon(Icons.circle), findsNWidgets(3));
    expect(find.byIcon(Icons.circle_outlined), findsNWidgets(3));

    final backspace = find.bySemanticsLabel('Backspace');
    await tester.ensureVisible(backspace);
    await tester.tap(backspace);
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.circle), findsNWidgets(2));
    expect(find.byIcon(Icons.circle_outlined), findsNWidgets(4));
  });

  testWidgets('incorrect PIN resets indicators', (tester) async {
    await openPinLogin(tester);

    await enterPin(tester, '111111');

    expect(find.text('Incorrect PIN. Please try again.'), findsOneWidget);
    expect(find.byIcon(Icons.circle), findsNothing);
    expect(find.byIcon(Icons.circle_outlined), findsNWidgets(6));

    await enterPin(tester, '7');

    expect(find.byIcon(Icons.circle), findsOneWidget);
    expect(find.text('Incorrect PIN. Please try again.'), findsNothing);
  });

  testWidgets('capture hides PIN indicators', (tester) async {
    final platform = await openPinLogin(tester);

    await enterPin(tester, '12');
    expect(find.byIcon(Icons.circle), findsNWidgets(2));

    platform.events.add(true);
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.circle), findsNothing);
    expect(find.byIcon(Icons.circle_outlined), findsNothing);

    platform.events.add(false);
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.circle), findsNothing);
    expect(find.byIcon(Icons.circle_outlined), findsNWidgets(6));
  });

  for (final flow in ['PIN login', 'Transaction approval']) {
    for (final announce in [false, true]) {
      testWidgets('digit labels in $flow with announcement $announce',
          (tester) async {
        await tester.binding.setSurfaceSize(const Size(420, 1100));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final platform = installFakePlatform();
        await tester.pumpWidget(const MyApp());
        if (announce) {
          await tester.tap(find.text('Announce digits'));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text(flow));
        await tester.pumpAndSettle();

        void checkLabels() {
          expect(find.bySemanticsLabel('Keypad key'),
              findsNWidgets(announce ? 0 : 10));
          for (var digit = 0; digit < 10; digit++) {
            final key = find.bySemanticsLabel('$digit');
            expect(key, announce ? findsOneWidget : findsNothing);
            if (announce) {
              expect(
                  tester.getSemantics(key),
                  matchesSemantics(
                    label: '$digit',
                    textDirection: TextDirection.ltr,
                    isButton: true,
                    hasEnabledState: true,
                    isEnabled: true,
                    hasTapAction: true,
                  ));
              expect(
                  tester.getCenter(key), tester.getCenter(find.text('$digit')));
            }
          }
        }

        checkLabels();
        final keypad = tester
            .widget<SecureScrambleKeypad>(find.byType(SecureScrambleKeypad));
        final before = keypad.controller.value.layout;
        if (announce) {
          tester.semantics.tap(find.semantics.byLabel('8'));
          await tester.pumpAndSettle();
        } else {
          await enterPin(tester, '8');
        }
        expect(keypad.controller.value.layout, isNot(same(before)));
        checkLabels();
        final progress = find.bySemanticsLabel('PIN entry');
        expect(tester.getSemantics(progress).value, '1 of 6 digits entered');

        platform.events.add(true);
        await tester.pumpAndSettle();
        expect(find.byType(GridView), findsNothing);
        expect(find.bySemanticsLabel(RegExp(r'^(Keypad key|[0-9]|Backspace)$')),
            findsNothing);
        expect(progress, findsNothing);

        platform.events.add(false);
        await tester.pumpAndSettle();
        checkLabels();
        expect(tester.getSemantics(progress).value, '0 of 6 digits entered');
      });
    }
  }

  testWidgets('PIN semantics expose progress without digit values',
      (tester) async {
    await openPinLogin(tester);

    await enterPin(tester, '827');

    final node = tester.getSemantics(
      find.bySemanticsLabel('PIN entry'),
    );

    expect(node.value, '3 of 6 digits entered');
    expect(node.value, isNot(contains('827')));
  });

  testWidgets('shows six empty PIN indicators', (tester) async {
    await openPinLogin(tester);

    expect(find.byIcon(Icons.circle_outlined), findsNWidgets(6));
    expect(find.byIcon(Icons.circle), findsNothing);
  });

  testWidgets('allows retry after incorrect PIN', (tester) async {
    await openPinLogin(tester);

    await enterPin(tester, '111111');

    expect(
      find.text('Incorrect PIN. Please try again.'),
      findsOneWidget,
    );

    expect(find.byType(SecureScrambleKeypad), findsOneWidget);

    await enterPin(tester, '123456');

    expect(find.text('Developer tools'), findsOneWidget);
    expect(find.text('Demo login successful'), findsOneWidget);
    expect(find.byType(SecureScrambleKeypad), findsNothing);
  });

  testWidgets('cancelling login returns home', (tester) async {
    await openPinLogin(tester);

    await enterPin(tester, '12');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Developer tools'), findsOneWidget);
    expect(find.text('Demo login successful'), findsNothing);
    expect(find.byType(SecureScrambleKeypad), findsNothing);
  });

  testWidgets('capture clears login and hides keypad', (tester) async {
    final platform = await openPinLogin(tester);

    await enterPin(tester, '12');

    final keypad = tester.widget<SecureScrambleKeypad>(
      find.byType(SecureScrambleKeypad),
    );

    expect(keypad.controller.value.enteredLength, 2);

    platform.events.add(true);
    await tester.pumpAndSettle();

    expect(keypad.controller.value.enteredLength, 0);
    expect(keypad.controller.value.isLocked, isTrue);

    expect(
      find.text('Screen capture detected. Keypad hidden for your security.'),
      findsOneWidget,
    );

    platform.events.add(false);
    await tester.pumpAndSettle();

    expect(keypad.controller.value.isLocked, isFalse);
    expect(find.text('7'), findsOneWidget);
  });
}
