import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';
import 'package:secure_scramble_keypad_example/main.dart';

import '../test/enter_pin.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Call the channels directly so unsupported-platform fallbacks cannot hide
  // a missing plugin or an unimplemented native method.
  const methods = MethodChannel('secure_scramble_keypad/methods');
  const events = EventChannel('secure_scramble_keypad/events');
  const deadline = Duration(seconds: 10);

  testWidgets('native protection cycle and initial capture event', (_) async {
    final platform = SecureScrambleKeypadPlatform.instance;
    expect(await platform.getScreenProtectionStatus().timeout(deadline),
        ScreenProtectionStatus.inactive);
    await methods
        .invokeMethod<void>('enableScreenProtection')
        .timeout(deadline);
    try {
      final captured = await methods
          .invokeMethod<bool>('isScreenCaptured')
          .timeout(deadline);
      expect(captured, isA<bool>());

      expect(
          await platform
              .getScreenProtectionStatus(requireMonitoring: true)
              .timeout(deadline),
          ScreenProtectionStatus.unavailable);
      final states = StreamIterator<dynamic>(events.receiveBroadcastStream());
      try {
        expect(await states.moveNext().timeout(deadline), isTrue,
            reason: 'Expected an initial capture event');
        expect(states.current, isA<bool>());
        final status = await platform
            .getScreenProtectionStatus(requireMonitoring: true)
            .timeout(deadline);
        if (status == ScreenProtectionStatus.windowOnly) {
          expect(defaultTargetPlatform, TargetPlatform.android);
          expect(captured, isFalse);
        } else {
          expect(
              status,
              captured == true
                  ? ScreenProtectionStatus.captured
                  : ScreenProtectionStatus.operational);
        }
      } finally {
        await states.cancel().timeout(deadline);
      }
    } finally {
      await methods
          .invokeMethod<void>('disableScreenProtection')
          .timeout(deadline);
      expect(await platform.getScreenProtectionStatus().timeout(deadline),
          ScreenProtectionStatus.inactive);
    }
  });

  testWidgets('native capture query and both subscriptions agree while idle',
      (_) async {
    final captured =
        await methods.invokeMethod<bool>('isScreenCaptured').timeout(deadline);
    expect(captured, isFalse);

    final states = SecureScrambleKeypadPlatform.instance.onScreenCaptureChanged;
    // Stream.first cancels each subscription after its initial native event.
    for (var i = 0; i < 2; i++) {
      expect(await states.first.timeout(deadline), captured);
    }
  });

  testWidgets('login clears a rejected PIN and accepts a retry',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('PIN login'));
    await tester.pumpAndSettle();

    await enterPin(tester, '111111');
    expect(find.text('Incorrect PIN. Please try again.'), findsOneWidget);
    expect(find.byIcon(Icons.circle_outlined), findsNWidgets(6));

    await enterPin(tester, '123456');
    expect(find.text('Demo login successful'), findsOneWidget);
    expect(find.byType(SecureScrambleKeypad), findsNothing);
  });

  testWidgets('cancelling clears partial entry before demo approval',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    final transaction = find.text('Transaction approval');
    await tester.tap(transaction);
    await tester.pumpAndSettle();
    await enterPin(tester, '12');
    expect(find.byIcon(Icons.circle), findsNWidgets(2));

    final cancel = find.text('Cancel');
    await tester.ensureVisible(cancel);
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(find.text('Demo transaction approved'), findsNothing);

    await tester.tap(transaction);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.circle_outlined), findsNWidgets(6));

    await enterPin(tester, '123456');
    expect(find.text('Demo transaction approved'), findsOneWidget);
    expect(find.byType(SecureScrambleKeypad), findsNothing);
  });
}
