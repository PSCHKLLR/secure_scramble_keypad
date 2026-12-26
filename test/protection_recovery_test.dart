import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';

import 'widget_test.dart'
    show FakeProtectionPlatform, buildKeypadApp, installFakePlatform;

void main() {
  late KeypadController controller;
  late FakeProtectionPlatform platform;
  void submit(String pin) {}

  setUp(() {
    controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);
    platform = installFakePlatform();
  });

  Widget keypad() => buildKeypadApp(controller,
      enablePlatformSecurity: true,
      onCompleted: submit,
      screenCapturedBuilder: (_) => const Text('Captured'));

  testWidgets(
      'failed enable announces a safe message and gates retry on a fresh query',
      (tester) async {
    final setup = platform.enableGate = Completer<void>();
    await tester.pumpWidget(keypad());
    expect(find.text('Retry'), findsNothing);
    setup.completeError(StateError('internal-only'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isA<StateError>());
    expect(find.byType(GridView), findsNothing);
    expect(find.text('Captured'), findsNothing);
    expect(find.textContaining('internal-only'), findsNothing);

    final message = find.bySemanticsLabel('Keypad protection unavailable.');
    expect(message, findsOneWidget);
    expect(
        tester.getSemantics(message),
        matchesSemantics(
          label: 'Keypad protection unavailable.',
          isLiveRegion: true,
          textDirection: TextDirection.ltr,
        ));
    expect(
        tester.getSemantics(find.text('Retry')),
        matchesSemantics(
          label: 'Retry',
          isButton: true,
          hasTapAction: true,
          textDirection: TextDirection.ltr,
        ));

    final nextSetup = platform.enableGate = Completer<void>();
    final query = platform.captureGate = Completer<bool>();
    await tester.tap(find.text('Retry'));
    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(platform.calls, ['enable', 'enable']);
    expect(platform.captureQueries, 0);
    expect(find.byType(GridView), findsNothing);
    nextSetup.complete();
    await tester.pump();
    expect(platform.captureQueries, 1);
    expect(find.byType(GridView), findsNothing);
    query.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('Captured'), findsOneWidget);
    expect(find.byType(GridView), findsNothing);
    platform.captureEvents.add(false);
    await tester.pumpAndSettle();
    await tester.tap(find.text('4'));
    expect(controller.value.enteredLength, 1);
    await tester.pumpWidget(const SizedBox());
    expect(platform.calls, ['enable', 'enable', 'disable']);
    expect(platform.captureEvents.hasListener, isFalse);
  });

  testWidgets(
      'repeated query failures release listeners and recover by keyboard',
      (tester) async {
    var query = platform.captureGate = Completer<bool>();
    // Give the bare WidgetsApp the initial focus scope a route normally owns.
    await tester.pumpWidget(WidgetsApp(
      color: const Color(0xFFFFFFFF),
      builder: (context, _) => FocusScope(
        autofocus: true,
        child: Center(
            child: SizedBox(
                width: 316,
                child: SecureScrambleKeypad(
                  controller: controller,
                  onCompleted: submit,
                ))),
      ),
    ));
    for (var attempt = 1; attempt <= 3; attempt++) {
      await tester.pump();
      expect(platform.captureQueries, attempt);
      expect(find.byType(GridView), findsNothing);
      expect(platform.captureEvents.hasListener, isTrue);
      query.completeError(StateError('query failed'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isA<StateError>());
      expect(platform.captureEvents.hasListener, isFalse);
      expect(find.text('Retry'), findsOneWidget);
      query = platform.captureGate = Completer<bool>();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(
          attempt == 2 ? LogicalKeyboardKey.space : LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Retry'), findsNothing);
    }
    query.complete(false);
    await tester.pumpAndSettle();
    expect(find.byType(GridView), findsOneWidget);
    expect(platform.captureQueries, 4);
    await tester.pumpWidget(const SizedBox());
    expect(platform.captureEvents.hasListener, isFalse);
    expect(platform.calls, ['enable', 'disable']);
  });

  testWidgets('stream termination clears input and reconnects to live events',
      (tester) async {
    await tester.pumpWidget(keypad());
    await tester.pumpAndSettle();
    await tester.tap(find.text('5'));
    await tester.pump();
    expect(controller.value.enteredLength, 1);
    unawaited(platform.captureEvents.close());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isA<StateError>());
    expect(controller.value.enteredLength, 0);
    expect(find.byType(GridView), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
    platform.captureEvents = StreamController<bool>.broadcast();
    tester.semantics.tap(find.semantics.byLabel('Retry'));
    await tester.pumpAndSettle();
    expect(platform.captureQueries, 2);
    expect(find.byType(GridView), findsOneWidget);
    platform.captureEvents.add(true);
    await tester.pumpAndSettle();
    expect(find.text('Captured'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    expect(platform.captureEvents.hasListener, isFalse);
    expect(platform.calls, ['enable', 'disable']);
  });

  testWidgets('custom retry ignores stale failures and late query results',
      (tester) async {
    final oldQuery = platform.captureGate = Completer<bool>();
    late VoidCallback retry;
    await tester.pumpWidget(WidgetsApp(
      color: const Color(0xFFFFFFFF),
      builder: (context, _) => Center(
          child: SizedBox(
        width: 316,
        child: SecureScrambleKeypad(
          controller: controller,
          onCompleted: submit,
          protectionErrorBuilder: (_, action) {
            retry = action;
            return GestureDetector(
                onTap: action, child: const Text('Try again'));
          },
        ),
      )),
    ));
    await tester.pump();
    platform.captureEvents.addError(StateError('internal-only'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isA<StateError>());
    expect(find.bySemanticsLabel('Try again'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
    final stale = retry;
    final newQuery = platform.captureGate = Completer<bool>();
    await tester.tap(find.text('Try again'));
    await tester.pump();
    oldQuery.complete(false);
    await tester.pumpAndSettle();
    expect(find.byType(GridView), findsNothing);
    newQuery.completeError(StateError('query failed'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isA<StateError>());
    stale();
    await tester.pumpAndSettle();
    expect(platform.captureQueries, 2);
    expect(find.text('Try again'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    retry();
    await tester.pump();
    expect(platform.captureEvents.hasListener, isFalse);
    expect(platform.calls, ['enable', 'disable']);
  });
}
