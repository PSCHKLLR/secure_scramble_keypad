---
title: PIN entry example
description: Connect the keypad controller to a host application verification callback.
---

## Basic usage

**Version 1.1.0 documentation:** this example targets the 1.1.0 API.

Mount this widget inside a Flutter screen, supplying your own asynchronous PIN verification method as `onSubmit`. Keep the callback and controller stable across rebuilds to avoid clearing partial entries.

```dart
import 'package:flutter/widgets.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';

/// A PIN entry screen component that delegates verification to its host.
class PinEntry extends StatefulWidget {
  /// Creates a keypad with the host's verification callback.
  const PinEntry({super.key, required this.onSubmit});

  /// Verifies the completed PIN; the keypad waits for this future.
  final Future<void> Function(String pin) onSubmit;

  @override
  State<PinEntry> createState() => _PinEntryState();
}

class _PinEntryState extends State<PinEntry> {
  final _controller = KeypadController(pinLength: 6);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: SizedBox(
          width: 320,
          child: SecureScrambleKeypad(
            controller: _controller,
            onCompleted: widget.onSubmit,
            scrambleAfterEveryTap: true,
          ),
        ),
      ),
    );
  }
}
```

Both demos and this snippet opt into shuffling after each accepted digit. By default, `scrambleAfterEveryTap` is false.

At width 320, allow about 430 logical pixels for the default grid. The wrapper above scrolls the full page. A keypad placed directly in a shorter panel scrolls its own rows. Aim for keys at least 48 × 48 logical pixels.

The sixth accepted digit completes entry. Returning the verification future keeps input locked until completion. A PIN is a string to preserve leading zeros, not an integer. The app must implement actual authentication and handle rejection; never log or retain real PINs in analytics or crash reports.

The delete button is at the trailing edge of the bottom row. To localize its
spoken label, pass your app's translation as `backspaceSemanticsLabel`
(unreleased). The default is `Backspace`, including for a custom button.

## Controller and display

Use one controller per independent keypad and dispose it with its owning state. `controller.value` exposes a read-only `KeypadState` with the shuffled layout, entered digit count, lock, capture and error state, not the digit buffer. Use `setError` for expected rejection, `clear` to discard entry and `lock` or `unlock` for manual input control. The default lifecycle policy clears on background transitions; choose `KeypadLifecycleClearPolicy.onInactive` to clear on inactive transitions too.

If the mounted keypad has confirmed capture, it retains the shield during protection opt-out and transfers its capture lock to a replacement controller. Independent capture, manual and submission locks remain separate. If monitoring fails while opting out, re-enable protection for a fresh check. Disposing the keypad releases only its own capture lock.

The keypad's capture shield does not cover your surrounding indicators, errors or account details. Hide sensitive surrounding UI separately when capture is reported.

## Keyboard entry (unreleased)

Tab and Shift+Tab traverse enabled built-in controls in reading order.
Enter and Space activate the outlined key once per press. Backspace joins
the traversal when there is a digit to delete. If a shuffle replaces the
focused digit, press Tab to choose a key again. Custom builders own their
keyboard behavior.

## Run the demo

Use Flutter 3.47.9 and start an Android emulator or iOS Simulator. From the repository root, follow the [example guide](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/trunk/example/README.md) or run the following commands.

```sh
cd example
flutter pub get --enforce-lockfile
flutter run
```

In the checkout, turn on **Announce digits** before opening either flow
to expose the shuffled digit labels to a screen reader. This is off by
default because others may hear the selected digits. Progress reports only
the count. See the [TalkBack and VoiceOver checks](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/trunk/example/README.md#screen-reader-checks).

The demo uses the fixed dummy PIN `123456`. Try `111111` to see rejected-entry retry feedback. The [login screen](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/f2b0ac85fb4b37756a2fc9870b69bee0f09d08d3/example/lib/screen/pin_login_screen.dart) and [transaction approval sheet](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/f2b0ac85fb4b37756a2fc9870b69bee0f09d08d3/example/lib/screen/transaction_approval_sheet.dart) share the [demo PIN widget](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/f2b0ac85fb4b37756a2fc9870b69bee0f09d08d3/example/lib/widgets/demo_pin_entry.dart). No real authentication or payment occurs.

With larger text, scroll to read the wrapped retry message and reach the keypad. The next digit clears the message.

See [installation](installation.md) and [platform support and limitations](platform-support.md).
