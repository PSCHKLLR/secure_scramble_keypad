import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Call the channels directly so unsupported-platform fallbacks cannot hide
  // a missing plugin or an unimplemented native method.
  const methods = MethodChannel('secure_scramble_keypad/methods');
  const events = EventChannel('secure_scramble_keypad/events');
  const deadline = Duration(seconds: 10);

  testWidgets('native protection cycle and initial capture event', (_) async {
    await methods
        .invokeMethod<void>('enableScreenProtection')
        .timeout(deadline);
    try {
      final captured = await methods
          .invokeMethod<bool>('isScreenCaptured')
          .timeout(deadline);
      expect(captured, isA<bool>());

      final states = StreamIterator<dynamic>(events.receiveBroadcastStream());
      try {
        expect(await states.moveNext().timeout(deadline), isTrue,
            reason: 'Expected an initial capture event');
        expect(states.current, isA<bool>());
      } finally {
        await states.cancel().timeout(deadline);
      }
    } finally {
      await methods
          .invokeMethod<void>('disableScreenProtection')
          .timeout(deadline);
    }
  });
}
