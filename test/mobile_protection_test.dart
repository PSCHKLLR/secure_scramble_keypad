import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';
import 'package:secure_scramble_keypad/src/platform/method_channel_keypad.dart';

import 'widget_test.dart' show buildKeypadApp;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late MethodChannelSecureScrambleKeypad platform;
  late KeypadController controller;
  late List<String> calls;
  late Object? status;

  setUp(() {
    final original = SecureScrambleKeypadPlatform.instance;
    platform = MethodChannelSecureScrambleKeypad();
    SecureScrambleKeypadPlatform.instance = platform;
    controller = KeypadController(pinLength: 4);
    calls = [];
    status = 'operational';
    addTearDown(() {
      messenger.setMockMethodCallHandler(platform.methodChannel, null);
      messenger.setMockStreamHandler(platform.eventChannel, null);
      SecureScrambleKeypadPlatform.instance = original;
      controller.dispose();
    });
  });

  Widget keypad() => buildKeypadApp(controller,
      enablePlatformSecurity: true, onCompleted: (_) {});

  void installChannels() {
    messenger.setMockMethodCallHandler(platform.methodChannel, (call) async {
      calls.add(call.method);
      if (call.method == 'getScreenProtectionStatus') {
        expect(call.arguments, isTrue);
        // Deliver the initial idle event before completing the native check.
        await Future<void>.delayed(Duration.zero);
        return status;
      }
      if (call.method == 'isScreenCaptured') return false;
      return null;
    });
    messenger.setMockStreamHandler(
        platform.eventChannel,
        MockStreamHandler.inline(
            onListen: (arguments, events) => events.success(false)));
  }

  for (final target in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('missing $target setup clears input and retries enable',
        (tester) async {
      // Isolate method registration from the event channel.
      installChannels();
      messenger.setMockMethodCallHandler(
          platform.methodChannel, (_) async => throw MissingPluginException());
      await controller.addDigit(2);
      await tester.pumpWidget(keypad());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isA<MissingPluginException>());
      expect(controller.value.enteredLength, 0);
      expect(find.byType(GridView), findsNothing);
      expect(find.text('Retry'), findsOneWidget);

      installChannels();
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.byType(GridView), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      expect(calls, [
        'enableScreenProtection',
        'getScreenProtectionStatus',
        'disableScreenProtection'
      ]);
    }, variant: TargetPlatformVariant.only(target));
  }

  testWidgets(
      'unavailable status overrides a negative event until a fresh check',
      (tester) async {
    installChannels();
    status = null;
    await tester.pumpWidget(keypad());
    for (final next in ['pending', 'unavailable', 'captured']) {
      await tester.pumpAndSettle();
      expect(tester.takeException(), isA<StateError>());
      expect(find.byType(GridView), findsNothing);
      expect(find.text('Retry'), findsOneWidget);
      status = next;
      await tester.tap(find.text('Retry'));
    }
    await tester.pumpAndSettle();
    expect(controller.value.isScreenCaptured, isTrue);
    expect(calls.where((c) => c == 'getScreenProtectionStatus'), hasLength(5));
    expect(find.byType(GridView), findsNothing);
    await tester.pumpWidget(const SizedBox());
    expect(calls.where((c) => c == 'enableScreenProtection'), hasLength(1));
    expect(calls.where((c) => c == 'disableScreenProtection'), hasLength(1));
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('retry reacquires a lost native request', (tester) async {
    status = 'inactive';
    installChannels();
    await tester.pumpWidget(keypad());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isA<StateError>());
    expect(find.byType(GridView), findsNothing);
    status = 'operational';
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.byType(GridView), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    expect(calls.where((c) => c == 'enableScreenProtection'), hasLength(2));
    expect(calls.where((c) => c == 'disableScreenProtection'), hasLength(1));
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('Android window protection works without recording detection',
      (tester) async {
    status = 'windowOnly';
    installChannels();
    await tester.pumpWidget(keypad());
    await tester.pumpAndSettle();
    expect(find.byType(GridView), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('desktop without a plugin keeps keypad input available',
      (tester) async {
    messenger.setMockMethodCallHandler(
        platform.methodChannel, (_) async => throw MissingPluginException());
    await tester.pumpWidget(keypad());
    await tester.pumpAndSettle();
    await tester.tap(find.text('3'));
    expect(controller.value.enteredLength, 1);
    await tester.pumpWidget(const SizedBox());
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
}
