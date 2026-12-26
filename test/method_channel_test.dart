import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';
import 'package:secure_scramble_keypad/src/platform/method_channel_keypad.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late MethodChannelSecureScrambleKeypad platform;
  late List<MethodCall> methodLog;

  setUp(() {
    platform = MethodChannelSecureScrambleKeypad();
    methodLog = <MethodCall>[];
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(platform.methodChannel, null);
    messenger.setMockStreamHandler(platform.eventChannel, null);
  });

  group('MethodChannelSecureScrambleKeypad', () {
    test('is the default platform instance', () {
      expect(
        SecureScrambleKeypadPlatform.instance,
        isA<MethodChannelSecureScrambleKeypad>(),
      );
    });

    test('invokes enableScreenProtection and disableScreenProtection',
        () async {
      messenger.setMockMethodCallHandler(
        platform.methodChannel,
        (MethodCall call) async {
          methodLog.add(call);
          return null;
        },
      );

      await platform.enableScreenProtection();
      await platform.disableScreenProtection();

      expect(
        methodLog.map((c) => c.method),
        equals(<String>['enableScreenProtection', 'disableScreenProtection']),
      );
    });

    test('returns native boolean from isScreenCaptured', () async {
      var captured = true;
      messenger.setMockMethodCallHandler(
        platform.methodChannel,
        (MethodCall call) async {
          methodLog.add(call);
          if (call.method == 'isScreenCaptured') return captured;
          return null;
        },
      );

      expect(await platform.isScreenCaptured(), isTrue);

      captured = false;
      expect(await platform.isScreenCaptured(), isFalse);
      expect(methodLog, hasLength(2));
    });

    test('defaults to false when isScreenCaptured returns null', () async {
      messenger.setMockMethodCallHandler(
        platform.methodChannel,
        (MethodCall call) async => null,
      );

      expect(await platform.isScreenCaptured(), isFalse);
    });

    test('handles MissingPluginException gracefully on method calls', () async {
      // No mock handler registered -> triggers MissingPluginException.
      await expectLater(platform.enableScreenProtection(), completes);
      await expectLater(platform.disableScreenProtection(), completes);
      expect(await platform.isScreenCaptured(), isFalse);
    });

    test('emits boolean values on onScreenCaptureChanged and ignores non-bools',
        () async {
      final previousPlatform = debugDefaultTargetPlatformOverride;

      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      addTearDown(() {
        debugDefaultTargetPlatformOverride = previousPlatform;
      });
      messenger.setMockStreamHandler(
        platform.eventChannel,
        MockStreamHandler.inline(
          onListen: (Object? arguments, MockStreamHandlerEventSink events) {
            events.success(true);
            events.success('ignored');
            events.success(false);
            events.endOfStream();
          },
        ),
      );

      await expectLater(
        platform.onScreenCaptureChanged,
        emitsInOrder(<Object>[true, false, emitsDone]),
      );
    });

    test('a new listener can monitor capture after native stream termination',
        () async {
      final previous = debugDefaultTargetPlatformOverride;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = previous);
      void startSession(bool captured) => messenger.setMockStreamHandler(
            platform.eventChannel,
            MockStreamHandler.inline(
              onListen: (arguments, events) {
                events.success(captured);
                events.endOfStream();
              },
            ),
          );

      startSession(false);
      final first = platform.onScreenCaptureChanged;
      expect(platform.onScreenCaptureChanged, same(first));
      await expectLater(first, emitsInOrder([false, emitsDone]));
      startSession(true);
      await expectLater(
        platform.onScreenCaptureChanged,
        emitsInOrder([true, emitsDone]),
      );
    });

    test('return empty stream on unsupported platform', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
      });
      expect(platform.expectsCaptureEvents, isFalse);
      await expectLater(platform.onScreenCaptureChanged, emitsDone);
    });
  });
}
