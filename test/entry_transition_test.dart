import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';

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
        expect(platform.captureEvents.hasListener, isFalse);
        expect(platform.calls, ['enable', 'disable']);
        expect(next.value.isScreenCaptured, isTrue);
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
}
