import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';
import 'dart:ui' show AppLifecycleState;

void main() {
  test('initializes with an empty PIN and shuffled layout', () {
    final controller = KeypadController(pinLength: 6);
    addTearDown(controller.dispose);

    expect(controller.pinLength, 6);
    expect(controller.value.enteredLength, 0);
    expect(controller.value.isLocked, isFalse);
    expect(controller.value.isScreenCaptured, isFalse);
    expect(controller.value.errorMessage, isNull);
    expect(
        controller.value.layout,
        unorderedEquals(
          List.generate(10, (index) => index),
        ));
  });

  test('rejects invalid PIN lengths', () async {
    expect(
      () => KeypadController(pinLength: 0),
      throwsArgumentError,
    );

    expect(
      () => KeypadController(pinLength: -1),
      throwsArgumentError,
    );
  });

  test('accepts digits up to the PIN length', () {
    final controller = KeypadController(pinLength: 2);
    addTearDown(controller.dispose);

    controller.addDigit(0);
    controller.addDigit(9);
    controller.addDigit(5);

    expect(controller.value.enteredLength, 2);
  });

  test('ignores digit entry while locked', () {
    final controller = KeypadController(pinLength: 6);
    addTearDown(controller.dispose);

    controller.lock();
    controller.addDigit(5);
    expect(controller.value.enteredLength, 0);

    controller.unlock();
    controller.addDigit(5);
    expect(controller.value.enteredLength, 1);
  });

  test('prevents external state replacement', () {
    final controller = KeypadController(pinLength: 6);
    addTearDown(controller.dispose);

    expect(
      () => controller.value = controller.value.copyWith(enteredLength: 100),
      throwsUnsupportedError,
    );
  });

  test('ignores input after disposal', () {
    final controller = KeypadController(pinLength: 6);
    controller.dispose();

    controller.addDigit(5);
    controller.lock();

    expect(controller.value.enteredLength, 0);
    expect(controller.value.isLocked, isFalse);
  });

  test('backspace removes the last digit', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.addDigit(4);
    controller.addDigit(8);
    controller.addDigit(2);

    controller.backspace();

    expect(controller.value.enteredLength, 2);
  });

  test('ignores backspace when empty', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.backspace();

    expect(controller.value.enteredLength, 0);
  });

  test('ignores backspace while locked', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.addDigit(7);
    controller.lock();
    controller.backspace();

    expect(controller.value.enteredLength, 1);
  });

  test('clears entered digits while preserving lock', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.addDigit(4);
    controller.addDigit(8);
    controller.lock();
    controller.clear();

    expect(controller.value.enteredLength, 0);
    expect(controller.value.isLocked, isTrue);
  });

  test('ignores backspace and clear after disposal', () {
    final controller = KeypadController(pinLength: 4);

    controller.addDigit(7);
    controller.dispose();

    controller.backspace();
    controller.clear();

    expect(controller.value.enteredLength, 1);
  });

  test('clears a fully populated PIN buffer', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    for (final digit in [1, 2, 3, 4]) {
      controller.addDigit(digit);
    }

    expect(controller.value.enteredLength, 4);
    controller.clear();
    expect(controller.value.enteredLength, 0);
  });

  test('disposes a fully populated PIN buffer', () {
    final controller = KeypadController(pinLength: 4);

    for (final digit in [1, 2, 3, 4]) {
      controller.addDigit(digit);
    }

    expect(controller.value.enteredLength, 4);
    expect(controller.dispose, returnsNormally);
  });

  test('sets and replaces validation errors', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.setError('Invalid PIN');
    expect(controller.value.errorMessage, 'Invalid PIN');

    controller.setError('Try again');
    expect(controller.value.errorMessage, 'Try again');
  });

  test('clears validation error with null', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.setError('Invalid PIN');
    controller.setError(null);

    expect(controller.value.errorMessage, isNull);
  });

  test('preserves error when clearing a locked PIN', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.addDigit(5);
    controller.lock();
    controller.setError('Invalid PIN');
    controller.clear();

    expect(controller.value.enteredLength, 0);
    expect(controller.value.isLocked, isTrue);
    expect(controller.value.errorMessage, 'Invalid PIN');
  });

  test('clears error only when digit is accepted', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.setError('Invalid PIN');
    controller.lock();
    controller.addDigit(5);
    expect(controller.value.errorMessage, 'Invalid PIN');

    controller.unlock();
    controller.addDigit(5);
    expect(controller.value.errorMessage, isNull);
  });

  test('ignores error updates after disposal', () {
    final controller = KeypadController(pinLength: 4);
    controller.dispose();

    controller.setError('Invalid PIN');

    expect(controller.value.errorMessage, isNull);
  });

  test('avoids repeated error notifications', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    var notifications = 0;
    controller.addListener(() => notifications++);

    controller.setError('Invalid PIN');
    controller.setError('Invalid PIN');

    expect(notifications, 1);
  });

  test('reshuffle generates a valid digit layout', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    final previousLayout = controller.value.layout;

    controller.reshuffle();

    expect(controller.value.layout, isNot(same(previousLayout)));
    expect(
      controller.value.layout,
      unorderedEquals(List.generate(10, (index) => index)),
    );
  });

  test('reshuffle preserves entered length and error', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.addDigit(4);
    controller.addDigit(8);
    controller.setError('Invalid PIN');

    controller.reshuffle();

    expect(controller.value.enteredLength, 2);
    expect(controller.value.errorMessage, 'Invalid PIN');
  });

  test('ignores reshuffle while locked', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.lock();
    final previousState = controller.value;

    controller.reshuffle();

    expect(controller.value, same(previousState));
  });

  test('ignores reshuffle after disposal', () {
    final controller = KeypadController(pinLength: 4);
    final previousState = controller.value;

    controller.dispose();
    controller.reshuffle();

    expect(controller.value, same(previousState));
  });

  test('reshuffle notifies listeners once', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    var notifications = 0;
    controller.addListener(() => notifications++);

    controller.reshuffle();

    expect(notifications, 1);
  });

  test('capture clears PIN and locks input', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.addDigit(4);
    controller.addDigit(8);

    controller.handleScreenCaptureChanged(true);

    expect(controller.value.enteredLength, 0);
    expect(controller.value.isScreenCaptured, isTrue);
    expect(controller.value.isLocked, isTrue);
  });

  test('blocks keypad interaction during capture', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.handleScreenCaptureChanged(true);
    final previousState = controller.value;

    controller.addDigit(5);
    controller.backspace();
    controller.reshuffle();
    controller.unlock();

    expect(controller.value, same(previousState));
  });

  test('resumes input when capture stops', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.handleScreenCaptureChanged(true);
    controller.handleScreenCaptureChanged(false);

    expect(controller.value.isScreenCaptured, isFalse);
    expect(controller.value.isLocked, isFalse);

    controller.addDigit(5);
    expect(controller.value.enteredLength, 1);
  });

  test('preserves manual lock after capture stops', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.lock();
    controller.handleScreenCaptureChanged(true);
    controller.handleScreenCaptureChanged(false);

    expect(controller.value.isLocked, isTrue);
    expect(controller.value.isScreenCaptured, isFalse);
  });

  test('remembers manual lock requested during capture', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.handleScreenCaptureChanged(true);
    controller.lock();
    controller.handleScreenCaptureChanged(false);

    expect(controller.value.isLocked, isTrue);
  });

  test('keeps capture protection after manual unlock', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.lock();
    controller.handleScreenCaptureChanged(true);
    controller.unlock();

    expect(controller.value.isLocked, isTrue);

    controller.handleScreenCaptureChanged(false);
    expect(controller.value.isLocked, isFalse);
  });

  test('publishes capture transition exactly once', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.addDigit(5);
    var notifications = 0;
    controller.addListener(() => notifications++);

    controller.handleScreenCaptureChanged(true);
    controller.handleScreenCaptureChanged(true);

    expect(notifications, 1);
  });

  test('ignores capture events after disposal', () {
    final controller = KeypadController(pinLength: 4);
    final previousState = controller.value;

    controller.dispose();
    controller.handleScreenCaptureChanged(true);

    expect(controller.value, same(previousState));
  });

  for (final state in [
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.detached,
  ]) {
    test('default policy clears PIN on $state', () {
      final controller = KeypadController(pinLength: 4);
      addTearDown(controller.dispose);

      controller.addDigit(5);
      controller.handleAppLifecycleChanged(state);

      expect(controller.value.enteredLength, 0);
    });
  }

  test('default policy preserves PIN when inactive', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.addDigit(5);
    controller.handleAppLifecycleChanged(
      AppLifecycleState.inactive,
    );

    expect(controller.value.enteredLength, 1);
  });

  test('onInactive clears PIN when inactive', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.addDigit(5);
    controller.handleAppLifecycleChanged(
      AppLifecycleState.inactive,
      policy: KeypadLifecycleClearPolicy.onInactive,
    );

    expect(controller.value.enteredLength, 0);
  });

  test('none preserves PIN across lifecycle changes', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.addDigit(5);

    for (final state in AppLifecycleState.values) {
      controller.handleAppLifecycleChanged(
        state,
        policy: KeypadLifecycleClearPolicy.none,
      );
      expect(controller.value.enteredLength, 1);
    }
  });

  test('background clearing preserves manual lock', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.addDigit(5);
    controller.lock();
    controller.handleAppLifecycleChanged(
      AppLifecycleState.paused,
    );

    expect(controller.value.enteredLength, 0);
    expect(controller.value.isLocked, isTrue);
  });

  test('resumed preserves PIN under every policy', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.addDigit(5);

    for (final policy in KeypadLifecycleClearPolicy.values) {
      controller.handleAppLifecycleChanged(
        AppLifecycleState.resumed,
        policy: policy,
      );
      expect(controller.value.enteredLength, 1);
    }
  });

  test('ignores lifecycle changes after disposal', () {
    final controller = KeypadController(pinLength: 4);
    controller.addDigit(5);

    final previousState = controller.value;
    controller.dispose();

    controller.handleAppLifecycleChanged(
      AppLifecycleState.paused,
    );

    expect(controller.value, same(previousState));
  });

  for (final state in [
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.detached,
  ]) {
    test('onInactive also clears PIN on $state', () {
      final controller = KeypadController(pinLength: 4);
      addTearDown(controller.dispose);

      controller.addDigit(5);
      controller.handleAppLifecycleChanged(
        state,
        policy: KeypadLifecycleClearPolicy.onInactive,
      );
      expect(controller.value.enteredLength, 0);
    });
  }

  test('does not submit an incomplete PIN', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    var submissions = 0;

    for (final digit in [1, 2, 3]) {
      controller.addDigit(digit, onCompleted: (_) => submissions++);
    }

    expect(submissions, 0);
  });

  test('submits completed PIN with leading zeros', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    String? submittedPin;

    for (final digit in [0, 4, 8, 2]) {
      controller.addDigit(digit, onCompleted: (pin) => submittedPin = pin);
    }

    expect(submittedPin, '0482');
  });

  test('extra digits do not trigger duplicate submission', () async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    var submissions = 0;
    final completer = Completer<void>();

    Future<void> submit(String pin) async {
      submissions++;
      await completer.future;
    }

    final attempts = [
      for (final digit in [1, 2, 3, 4, 5, 6])
        controller.addDigit(digit, onCompleted: submit),
    ];

    expect(submissions, 1);
    expect(controller.value.enteredLength, 4);

    completer.complete();
    await Future.wait(attempts);

    expect(controller.value.enteredLength, 0);
  });

  test('does not submit while locked', () {
    final controller = KeypadController(pinLength: 1);
    addTearDown(controller.dispose);

    var submissions = 0;

    controller.lock();
    controller.addDigit(5, onCompleted: (_) => submissions++);

    expect(submissions, 0);
  });

  test('does not submit during screen capture', () {
    final controller = KeypadController(pinLength: 1);
    addTearDown(controller.dispose);

    var submissions = 0;

    controller.handleScreenCaptureChanged(true);
    controller.addDigit(5, onCompleted: (_) => submissions++);

    expect(submissions, 0);
  });

  test('cancels submission when listener clears PIN', () {
    final controller = KeypadController(pinLength: 1);
    addTearDown(controller.dispose);

    var submissions = 0;

    controller.addListener(() {
      if (controller.value.enteredLength == 1) controller.clear();
    });

    controller.addDigit(5, onCompleted: (_) => submissions++);

    expect(submissions, 0);
    expect(controller.value.enteredLength, 0);
  });

  test('preserves original completion callback', () {
    final controller = KeypadController(pinLength: 2);
    addTearDown(controller.dispose);

    var originalCalls = 0;
    var replacementCalls = 0;

    controller.addDigit(1, onCompleted: (_) => originalCalls++);
    controller.addDigit(2, onCompleted: (_) => replacementCalls++);

    expect(originalCalls, 1);
    expect(replacementCalls, 0);
  });

  test('rejects callback attached halfway through entry', () {
    final controller = KeypadController(pinLength: 2);
    addTearDown(controller.dispose);

    var submissions = 0;

    controller.addDigit(1);
    controller.addDigit(2, onCompleted: (_) => submissions++);

    expect(submissions, 0);
  });

  test('allows new callback after clear', () {
    final controller = KeypadController(pinLength: 2);
    addTearDown(controller.dispose);

    var submissions = 0;

    controller.addDigit(1, onCompleted: (_) => fail('Old callback'));
    controller.clear();

    controller.addDigit(3, onCompleted: (_) => submissions++);
    controller.addDigit(4);

    expect(submissions, 1);
  });

  test('resets callback after backspacing to empty', () {
    final controller = KeypadController(pinLength: 2);
    addTearDown(controller.dispose);

    var submissions = 0;

    controller.addDigit(1, onCompleted: (_) => fail('Old callback'));
    controller.backspace();

    controller.addDigit(3, onCompleted: (_) => submissions++);
    controller.addDigit(4);

    expect(submissions, 1);
  });

  test('preserves callback after partial backspace', () {
    final controller = KeypadController(pinLength: 3);
    addTearDown(controller.dispose);

    var submissions = 0;

    controller.addDigit(1, onCompleted: (_) => submissions++);
    controller.addDigit(2);
    controller.backspace();

    controller.addDigit(3);
    controller.addDigit(4);

    expect(submissions, 1);
  });

  test('rejects invalid digits', () async {
    final controller = KeypadController(pinLength: 6);
    addTearDown(controller.dispose);

    await expectLater(controller.addDigit(-1), throwsRangeError);
    await expectLater(controller.addDigit(10), throwsRangeError);

    expect(controller.value.enteredLength, 0);
  });

  test('locks input during asynchronous submission', () async {
    final controller = KeypadController(pinLength: 1);
    addTearDown(controller.dispose);
    final completer = Completer<void>();

    final pending = controller.addDigit(
      5,
      onCompleted: (_) => completer.future,
    );

    expect(controller.value.isLocked, isTrue);
    completer.complete();
    await pending;
    expect(controller.value.isLocked, isFalse);
  });

  test('blocks reentry while submission is pending', () async {
    final controller = KeypadController(pinLength: 1);
    addTearDown(controller.dispose);
    final completer = Completer<void>();

    final pending = controller.addDigit(
      5,
      onCompleted: (_) => completer.future,
    );

    controller.clear();
    await controller.addDigit(7);
    expect(controller.value.enteredLength, 0);

    completer.complete();
    await pending;
  });

  test('releases submission lock after callback failure', () async {
    final controller = KeypadController(pinLength: 1);
    addTearDown(controller.dispose);

    await expectLater(
      controller.addDigit(
        5,
        onCompleted: (_) async => throw StateError('Failed'),
      ),
      throwsStateError,
    );

    expect(controller.value.isLocked, isFalse);
  });

  test('submission preserves manual lock', () async {
    final controller = KeypadController(pinLength: 1);
    addTearDown(controller.dispose);

    await controller.addDigit(
      5,
      onCompleted: (_) async {
        controller.lock();
      },
    );

    expect(controller.value.isLocked, isTrue);
  });

  test('submission preserves capture protection', () async {
    final controller = KeypadController(pinLength: 1);
    addTearDown(controller.dispose);

    await controller.addDigit(
      5,
      onCompleted: (_) async {
        controller.handleScreenCaptureChanged(true);
      },
    );

    expect(controller.value.isLocked, isTrue);
    expect(controller.value.isScreenCaptured, isTrue);
  });

  test('handles disposal during submission', () async {
    final controller = KeypadController(pinLength: 1);
    final completer = Completer<void>();

    final pending = controller.addDigit(
      5,
      onCompleted: (_) => completer.future,
    );

    controller.dispose();
    completer.complete();

    await expectLater(pending, completes);
  });

  test('resets PIN after successful submission', () async {
    final controller = KeypadController(pinLength: 2);
    addTearDown(controller.dispose);

    await controller.addDigit(4, onCompleted: (_) async {});
    await controller.addDigit(8);

    expect(controller.value.enteredLength, 0);
    expect(controller.value.isLocked, isFalse);
  });

  test('resets PIN after submission failure', () async {
    final controller = KeypadController(pinLength: 1);
    addTearDown(controller.dispose);

    await expectLater(
      controller.addDigit(
        5,
        onCompleted: (_) async => throw StateError('Failed'),
      ),
      throwsStateError,
    );

    expect(controller.value.enteredLength, 0);
    expect(controller.value.isLocked, isFalse);
  });

  test('accepts a fresh PIN after submission', () async {
    final controller = KeypadController(pinLength: 2);
    addTearDown(controller.dispose);

    final submissions = <String>[];

    await controller.addDigit(1, onCompleted: submissions.add);
    await controller.addDigit(2);

    await controller.addDigit(3, onCompleted: submissions.add);
    await controller.addDigit(4);

    expect(submissions, ['12', '34']);
  });

  test('preserves validation error after submission', () async {
    final controller = KeypadController(pinLength: 1);
    addTearDown(controller.dispose);

    await controller.addDigit(
      5,
      onCompleted: (_) async {
        controller.setError('Invalid PIN');
      },
    );

    expect(controller.value.enteredLength, 0);
    expect(controller.value.errorMessage, 'Invalid PIN');
  });

  test('resets PIN while preserving manual lock', () async {
    final controller = KeypadController(pinLength: 1);
    addTearDown(controller.dispose);

    await controller.addDigit(
      5,
      onCompleted: (_) async {
        controller.lock();
      },
    );

    expect(controller.value.enteredLength, 0);
    expect(controller.value.isLocked, isTrue);
  });

  test('repeated clear avoids redundant notifications', () async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    await controller.addDigit(5);

    var notifications = 0;
    controller.addListener(() => notifications++);

    controller.clear();
    controller.clear();

    expect(controller.value.enteredLength, 0);
    expect(notifications, 1);
  });

  test('allows repeated disposal safely', () async {
    final controller = KeypadController(pinLength: 4);

    await controller.addDigit(5);

    controller.dispose();

    expect(controller.dispose, returnsNormally);
  });

  test('stale callback cannot clear a newer entry', () async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    void original(String pin) {}
    void replacement(String pin) {}

    await controller.addDigit(1, onCompleted: original);
    controller.clear();
    await controller.addDigit(2, onCompleted: replacement);

    controller.clearIfOwnedBy(original);

    expect(controller.value.enteredLength, 1);
  });

  test('ignores ownership cleanup after disposal', () async {
    final controller = KeypadController(pinLength: 4);

    void submit(String pin) {}

    await controller.addDigit(5, onCompleted: submit);
    final previousState = controller.value;

    controller.dispose();
    controller.clearIfOwnedBy(submit);

    expect(controller.value, same(previousState));
  });

  test('reshuffles on accepted digit with one notification', () async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    final previousLayout = controller.value.layout;
    var notifications = 0;
    controller.addListener(() => notifications++);

    await controller.addDigit(5, scrambleAfterEveryTap: true);

    expect(controller.value.layout, isNot(same(previousLayout)));
    expect(controller.value.enteredLength, 1);
    expect(notifications, 1);
  });

  test('rejected digit does not reshuffle layout', () async {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    controller.lock();
    final previousLayout = controller.value.layout;

    await controller.addDigit(7, scrambleAfterEveryTap: true);

    expect(controller.value.layout, same(previousLayout));
    expect(controller.value.enteredLength, 0);
  });

  test('capture invalidates callbacks once per capture', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    final initial = controller.privacyRevision;

    controller.handleScreenCaptureChanged(true);
    controller.handleScreenCaptureChanged(true);
    controller.handleScreenCaptureChanged(false);

    expect(controller.privacyRevision, initial + 1);
  });

  test('preserving lifecycle events retain privacy revision', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    final initial = controller.privacyRevision;

    controller.handleAppLifecycleChanged(AppLifecycleState.inactive);

    controller.handleAppLifecycleChanged(
      AppLifecycleState.paused,
      policy: KeypadLifecycleClearPolicy.none,
    );

    expect(controller.privacyRevision, initial);
  });

  test('empty privacy clear invalidates callbacks and notifies once', () {
    final controller = KeypadController(pinLength: 4);
    addTearDown(controller.dispose);

    var notifications = 0;
    controller.addListener(() => notifications++);

    final initial = controller.privacyRevision;

    controller.handleAppLifecycleChanged(AppLifecycleState.paused);

    expect(controller.privacyRevision, initial + 1);
    expect(controller.value.enteredLength, 0);
    expect(notifications, 1);
  });
}
