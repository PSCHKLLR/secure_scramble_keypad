import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';
import 'package:secure_scramble_keypad/src/widgets/default_key_button.dart';

import 'widget_test.dart' show buildKeypadApp, installFakePlatform;

void main() {
  void submit(String pin) {}
  void otherSubmit(String pin) {}

  for (final change in [
    'controller',
    'handler',
    'privacy',
    'clear',
    'delete',
    'shuffle',
    'parent'
  ]) {
    testWidgets('held digit across $change update', (tester) async {
      final first = KeypadController(pinLength: 4);
      final second = KeypadController(pinLength: 4);
      addTearDown(first.dispose);
      addTearDown(second.dispose);
      await tester.pumpWidget(buildKeypadApp(first, onCompleted: submit));
      if (change == 'clear' || change == 'delete') {
        await tester.tap(find.text('1'));
        await tester.pump();
      }
      final press = await tester.startGesture(tester.getCenter(find.text('3')));
      final current = change == 'controller' ? second : first;
      if (change == 'clear') first.clear();
      if (change == 'delete') first.backspace();
      if (change == 'privacy') {
        first.handleAppLifecycleChanged(AppLifecycleState.paused);
      }
      if (change == 'shuffle') {
        final cell = first.value.layout.indexOf(3);
        for (var i = 0; i < 20 && first.value.layout[cell] == 3; i++) {
          first.reshuffle();
        }
      }
      await tester.pumpWidget(buildKeypadApp(current,
          onCompleted: change == 'handler' ? otherSubmit : submit));
      await press.up();
      await tester.pump();
      final expected = change == 'parent' ? 1 : 0;
      expect(current.value.enteredLength, expected);
      await tester.tap(find.text('3'));
      await tester.pump();
      expect(current.value.enteredLength, expected + 1);
    });
  }

  testWidgets('semantics activation works after a privacy clear',
      (tester) async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);
    await tester.pumpWidget(buildKeypadApp(controller, onCompleted: submit));
    controller.handleAppLifecycleChanged(AppLifecycleState.paused);
    await tester.pump();
    final key =
        tester.widget<Semantics>(find.bySemanticsLabel('Keypad key').first);
    key.properties.onTap!();
    await tester.pump();
    expect(controller.value.enteredLength, 1);
  });

  testWidgets('a held digit cannot start the next entry after submission',
      (tester) async {
    final controller = KeypadController(pinLength: 1);
    addTearDown(controller.dispose);
    var submissions = 0;
    await tester.pumpWidget(buildKeypadApp(controller, onCompleted: (_) {
      submissions++;
    }));
    final press = await tester.startGesture(tester.getCenter(find.text('3')));
    await controller.addDigit(4, onCompleted: submit);
    await tester.pump();
    await press.up();
    await tester.pump();
    expect(submissions, 0);
    await tester.tap(find.text('3'));
    await tester.pump();
    expect(submissions, 1);
  });

  testWidgets('held backspace cannot edit a replacement controller',
      (tester) async {
    final first = KeypadController(pinLength: 4);
    final second = KeypadController(pinLength: 4);
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    await first.addDigit(1);
    await second.addDigit(2);
    await tester.pumpWidget(buildKeypadApp(first, onCompleted: submit));
    final key = find.bySemanticsLabel('Backspace');
    final press = await tester.startGesture(tester.getCenter(key));
    await tester.pumpWidget(buildKeypadApp(second, onCompleted: submit));
    await press.up();
    await tester.pump();
    expect(second.value.enteredLength, 1);
    await tester.tap(key);
    expect(second.value.enteredLength, 0);
  });

  testWidgets('opt out preserves a capture reported by another owner',
      (tester) async {
    final platform = installFakePlatform();
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);
    await tester
        .pumpWidget(buildKeypadApp(controller, enablePlatformSecurity: true));
    await tester.pumpAndSettle();
    controller.handleScreenCaptureChanged(true);
    await tester.pumpWidget(buildKeypadApp(controller));
    await tester.pumpAndSettle();
    expect(platform.captureEvents.hasListener, isFalse);
    expect(controller.value.isScreenCaptured, isTrue);
  });

  for (final mode in [
    'normal',
    'startup',
    'manual',
    'submitting',
    'reenable',
    'dispose',
    'replace'
  ]) {
    testWidgets('opt out during capture with $mode', (tester) async {
      final platform = installFakePlatform();
      final controller = KeypadController(pinLength: 1);
      addTearDown(controller.dispose);
      final pending = Completer<void>();
      Future<void> verify(String pin) => pending.future;
      Widget build(bool enabled) => buildKeypadApp(controller,
          onCompleted: verify, enablePlatformSecurity: enabled);
      platform.captured = mode == 'startup';
      await tester.pumpWidget(build(true));
      await tester.pumpAndSettle();
      if (mode == 'manual') controller.lock();
      if (mode == 'submitting') {
        await tester.tap(find.text('2'));
        await tester.pump();
      }
      if (mode != 'startup') platform.captureEvents.add(true);
      await tester.pumpAndSettle();
      await tester.pumpWidget(build(false));
      await tester.pumpAndSettle();
      expect(controller.value.isScreenCaptured, isTrue);
      expect(find.text('2'), findsNothing);
      if (mode == 'dispose' || mode == 'replace') {
        final next = KeypadController(pinLength: 1);
        addTearDown(next.dispose);
        next.handleScreenCaptureChanged(true);
        await tester.pumpWidget(mode == 'dispose'
            ? const SizedBox()
            : buildKeypadApp(next, onCompleted: submit));
        await tester.pumpAndSettle();
        expect(controller.value.isScreenCaptured, isFalse);
        expect(next.value.isScreenCaptured, isTrue);
        if (mode == 'replace') {
          expect(platform.captureEvents.hasListener, isTrue);
          expect(platform.calls, ['enable']);
          platform.captureEvents.add(false);
          await tester.pumpAndSettle();
          expect(next.value.isScreenCaptured, isTrue);
          expect(next.value.isLocked, isTrue);
        }
        expect(platform.captureEvents.hasListener, isFalse);
        expect(platform.calls, ['enable', 'disable']);
        return;
      }
      if (mode == 'reenable') {
        platform.captured = true;
        await tester.pumpWidget(build(true));
        await tester.pumpAndSettle();
        expect(controller.value.isScreenCaptured, isTrue);
      }
      platform.captureEvents.add(false);
      await tester.pumpAndSettle();
      expect(controller.value.isScreenCaptured, isFalse);
      expect(
          controller.value.isLocked, mode == 'manual' || mode == 'submitting');
      expect(platform.captureEvents.hasListener, mode == 'reenable');
      controller.unlock();
      pending.complete();
      await tester.pumpAndSettle();
      expect(controller.value.isLocked, isFalse);
      expect(find.text('2'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(platform.calls.where((c) => c == 'enable').length,
          platform.calls.where((c) => c == 'disable').length);
    });
  }

  for (final later in [false, true]) {
    testWidgets('fresh controller stays shielded on opt-out, later=$later',
        (tester) async {
      final platform = installFakePlatform();
      final first = KeypadController(pinLength: 4);
      final next = KeypadController(pinLength: 4);
      addTearDown(first.dispose);
      addTearDown(next.dispose);
      Widget build(KeypadController controller, bool enabled) => buildKeypadApp(
            controller,
            onCompleted: submit,
            enablePlatformSecurity: enabled,
          );

      await tester.pumpWidget(build(first, true));
      await tester.pumpAndSettle();
      final staleTap = tester
          .widget<DefaultKeyButton>(
            find.byType(DefaultKeyButton).first,
          )
          .onTap!;
      await next.addDigit(7);
      platform.captureEvents.add(true);
      await tester.pumpAndSettle();
      if (later) {
        await tester.pumpWidget(build(first, false));
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(build(next, false));
      await tester.pumpAndSettle();
      expect(find.byType(GridView), findsNothing);
      expect(next.value.isScreenCaptured, isTrue);
      expect(next.value.isLocked, isTrue);
      expect(next.value.enteredLength, 0);
      expect(first.value.isScreenCaptured, isFalse);
      expect(platform.captureEvents.hasListener, isTrue);
      expect(platform.calls, ['enable']);

      // A stale callback, direct input and an independent negative report
      // must not release the privacy lock of the mounted session.
      staleTap();
      next.handleScreenCaptureChanged(false);
      await next.addDigit(9);
      await tester.pumpAndSettle();
      expect(next.value.enteredLength, 0);
      expect(find.byType(GridView), findsNothing);

      platform.captureEvents.add(false);
      await tester.pumpAndSettle();
      expect(next.value.isScreenCaptured, isFalse);
      expect(next.value.isLocked, isFalse);
      expect(find.byType(GridView), findsOneWidget);
      expect(platform.captureEvents.hasListener, isFalse);
      expect(platform.calls, ['enable', 'disable']);
      staleTap();
      await tester.pumpAndSettle();
      expect(next.value.enteredLength, 0);
      await tester.tap(find.text('3'));
      await tester.pump();
      expect(next.value.enteredLength, 1);
    });
  }

  testWidgets('transfer preserves independent manual and capture locks',
      (tester) async {
    final platform = installFakePlatform();
    final first = KeypadController(pinLength: 4);
    final next = KeypadController(pinLength: 4);
    addTearDown(first.dispose);
    addTearDown(next.dispose);

    first.handleScreenCaptureChanged(true);
    first.lock();
    await tester
        .pumpWidget(buildKeypadApp(first, enablePlatformSecurity: true));
    await tester.pumpAndSettle();
    expect(first.value.isScreenCaptured, isTrue);
    platform.captureEvents.add(true);
    await tester.pumpAndSettle();
    next.handleScreenCaptureChanged(true);
    next.lock();
    await tester.pumpWidget(buildKeypadApp(next));
    await tester.pumpAndSettle();
    expect(first.value.isScreenCaptured, isTrue);
    expect(first.value.isLocked, isTrue);
    expect(next.value.isScreenCaptured, isTrue);
    expect(platform.captureEvents.hasListener, isTrue);

    platform.captureEvents.add(false);
    await tester.pumpAndSettle();
    expect(next.value.isScreenCaptured, isTrue);
    next.handleScreenCaptureChanged(false);
    await tester.pumpAndSettle();
    expect(next.value.isScreenCaptured, isFalse);
    expect(next.value.isLocked, isTrue);
    next.unlock();
    expect(next.value.isLocked, isFalse);
    first.handleScreenCaptureChanged(false);
    expect(first.value.isLocked, isTrue);
  });

  testWidgets('swap after opt-out monitoring failure stays shielded',
      (tester) async {
    final platform = installFakePlatform();
    final first = KeypadController(pinLength: 4);
    final next = KeypadController(pinLength: 4);
    addTearDown(first.dispose);
    addTearDown(next.dispose);
    Widget build(KeypadController controller, bool enabled) => buildKeypadApp(
          controller,
          onCompleted: submit,
          enablePlatformSecurity: enabled,
        );
    await tester.pumpWidget(build(first, true));
    await tester.pumpAndSettle();
    platform.captureEvents.add(true);
    await tester.pumpAndSettle();
    await tester.pumpWidget(build(first, false));
    await tester.pumpAndSettle();
    platform.captureEvents.addError(StateError('Unavailable'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isA<StateError>());

    await tester.pumpWidget(build(next, false));
    await tester.pumpAndSettle();
    expect(find.byType(GridView), findsNothing);
    expect(next.value.isLocked, isTrue);
    await next.addDigit(8);
    expect(next.value.enteredLength, 0);
    expect(platform.calls, ['enable']);
    platform.captureEvents.add(false);
    await tester.pumpAndSettle();
    expect(next.value.isScreenCaptured, isTrue);
    expect(platform.captureEvents.hasListener, isFalse);

    final gate = Completer<bool>();
    platform.captureGate = gate;
    await tester.pumpWidget(build(next, true));
    await tester.pump();
    expect(find.byType(GridView), findsNothing);
    expect(next.value.isLocked, isTrue);
    platform.captureEvents.add(true);
    await tester.pump();
    gate.complete(false);
    await tester.pumpAndSettle();
    expect(next.value.isScreenCaptured, isTrue);
    platform.captureEvents.add(false);
    await tester.pumpAndSettle();
    expect(next.value.isLocked, isFalse);
    expect(find.byType(GridView), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(platform.calls.where((c) => c == 'enable').length,
        platform.calls.where((c) => c == 'disable').length);
  });

  testWidgets('replacement during pending opt-out invalidates old query',
      (tester) async {
    final platform = installFakePlatform();
    final first = KeypadController(pinLength: 4);
    final next = KeypadController(pinLength: 4);
    addTearDown(first.dispose);
    addTearDown(next.dispose);
    final gate = Completer<bool>();
    platform.captureGate = gate;
    await tester
        .pumpWidget(buildKeypadApp(first, enablePlatformSecurity: true));
    await tester.pump();
    platform.captureEvents.add(true);
    await tester.pump();

    await tester.pumpWidget(buildKeypadApp(next, onCompleted: submit));
    await tester.pumpAndSettle();
    gate.complete(false);
    await tester.pumpAndSettle();
    expect(next.value.isScreenCaptured, isTrue);
    expect(find.byType(GridView), findsNothing);
    platform.captureEvents.add(false);
    await tester.pumpAndSettle();
    expect(next.value.isScreenCaptured, isFalse);
    expect(find.byType(GridView), findsOneWidget);
  });

  testWidgets('swap while pending submission preserves the submission lock',
      (tester) async {
    final platform = installFakePlatform();
    final first = KeypadController(pinLength: 4);
    final next = KeypadController(pinLength: 1);
    addTearDown(first.dispose);
    addTearDown(next.dispose);
    final pending = Completer<void>();
    final submission = next.addDigit(6, onCompleted: (_) => pending.future);
    await tester
        .pumpWidget(buildKeypadApp(first, enablePlatformSecurity: true));
    await tester.pumpAndSettle();
    platform.captureEvents.add(true);
    await tester.pumpAndSettle();
    await tester.pumpWidget(buildKeypadApp(next, onCompleted: submit));
    await tester.pumpAndSettle();
    expect(next.value.isScreenCaptured, isTrue);
    expect(next.value.isLocked, isTrue);
    expect(next.value.enteredLength, 0);
    platform.captureEvents.add(false);
    await tester.pumpAndSettle();
    expect(next.value.isScreenCaptured, isFalse);
    expect(next.value.isLocked, isTrue);
    pending.complete();
    await submission;
    await tester.pumpAndSettle();
    expect(next.value.isLocked, isFalse);
  });

  testWidgets('capture transfer updates ancestor listeners outside build',
      (tester) async {
    final platform = installFakePlatform();
    final first = KeypadController(pinLength: 4);
    final next = KeypadController(pinLength: 4);
    addTearDown(first.dispose);
    addTearDown(next.dispose);
    Widget build(KeypadController controller, bool enabled) => WidgetsApp(
          color: const Color(0xFFFFFFFF),
          builder: (context, child) => ValueListenableBuilder<KeypadState>(
            valueListenable: controller,
            builder: (context, state, child) => Column(
              children: [
                Text(state.isScreenCaptured ? 'Captured' : 'Uncaptured'),
                SizedBox(
                  width: 316,
                  child: SecureScrambleKeypad(
                    controller: controller,
                    enablePlatformSecurity: enabled,
                    onCompleted: submit,
                  ),
                ),
              ],
            ),
          ),
        );

    await tester.pumpWidget(build(first, true));
    await tester.pumpAndSettle();
    platform.captureEvents.add(true);
    await tester.pumpAndSettle();
    expect(find.text('Captured'), findsOneWidget);

    await tester.pumpWidget(build(next, false));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Captured'), findsOneWidget);
    expect(find.byType(GridView), findsNothing);

    platform.captureEvents.add(false);
    await tester.pumpAndSettle();
    expect(find.text('Uncaptured'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
