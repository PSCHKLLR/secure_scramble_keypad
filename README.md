# secure_scramble_keypad

A Flutter PIN keypad that randomizes digit positions and responds to screen
capture signals on Android and iOS. Use it for flows such as [PIN login](example/lib/screen/pin_login_screen.dart)
and [transaction approval](example/lib/screen/transaction_approval_sheet.dart).

## Features

- Choose the PIN length, clear an entry, or lock input with `KeypadController`.
- Shuffle the digits at startup with `Random.secure()`. Enable
  `scrambleAfterEveryTap` to reshuffle after each accepted digit.
- Customize digit keys, backspace, the extra action and the capture shield
  without requiring Material or Cupertino widgets.
- Configure haptics, visual tap feedback and when the app clears a partial PIN.

## Installation

The package declares Flutter 3.27.0 or later and Dart 3.6.0 or later in the
3.x series. The native plugin targets Android API 24+ and iOS 15.0+.

To use a local checkout, place `secure_scramble_keypad/` beside your Flutter
app directory. Add the following entry under `dependencies` in your app's
`pubspec.yaml`, keeping your existing Flutter SDK dependency.

```yaml
dependencies:
  secure_scramble_keypad:
    path: ../secure_scramble_keypad
```

The path is relative to the app's `pubspec.yaml`. Adjust it if the checkout
is elsewhere. Run `flutter pub get` from the app directory, then stop and
rebuild the app so Flutter registers the native plugin.

## Basic usage

Add this widget to your app and place `PinEntry(onSubmit: verifyPin)` in a
screen. Supply your own `Future<void> verifyPin(String pin)` method to verify
the PIN and handle the result.

```dart
import 'package:flutter/widgets.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';

class PinEntry extends StatefulWidget {
  const PinEntry({super.key, required this.onSubmit});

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

The sixth digit triggers `onCompleted`. Keep the PIN as a string to preserve
leading zeros. Return the verification future so input stays locked until
it completes. Your app decides whether to accept the PIN and what to show next.

## Controller and lifecycle

Give each independent keypad its own `KeypadController` with a positive `pinLength`.
Keep it in the owning widget's state and dispose it when that state is removed.
Keep the `onCompleted` callback stable too. Replacing either the controller or
the callback clears the keypad's partial entry. For example, pass a method
such as `verifyPin` directly instead of creating a new closure on each build.

### Read progress and show errors

`controller.value` is a read-only `KeypadState`. It exposes the digit layout
(`layout`), the count of entered digits (`enteredLength`), `isLocked`,
`isScreenCaptured` and `errorMessage`. The entered digits stay out of this
snapshot. Use controller methods to change state.

In the example above, replace the `SizedBox` child with `_buildKeypad()` and
add this method inside `_PinEntryState`. It hides the count and any error
during capture and clears the entry on inactive transitions.

```dart
Widget _buildKeypad() {
  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      ValueListenableBuilder<KeypadState>(
        valueListenable: _controller,
        builder: (context, state, child) {
          if (state.isScreenCaptured) return const SizedBox.shrink();
          return Text(
            state.errorMessage ??
                '${state.enteredLength} of ${_controller.pinLength} digits entered',
          );
        },
      ),
      SecureScrambleKeypad(
        controller: _controller,
        onCompleted: widget.onSubmit,
        scrambleAfterEveryTap: true,
        lifecycleClearPolicy: KeypadLifecycleClearPolicy.onInactive,
      ),
    ],
  );
}
```

### Manage an entry

| Method | Effect |
| --- | --- |
| `backspace()` | Removes the last digit if input is unlocked and the entry has digits. |
| `clear()` | Wipes the entry, even while locked. Keeps the layout, error message and locks. |
| `setError(message)` | Updates the message. Pass `null` to dismiss it. The next accepted digit also clears it. |
| `lock()` / `unlock()` | Sets or releases the manual lock. Unlocking cannot override capture or a pending submission. |
| `reshuffle()` | Randomizes key positions without clearing the PIN. Ignored while locked. |

The widget forwards digit taps to `addDigit` and requires an `onCompleted`
callback for input. If you call `controller.addDigit(digit, onCompleted: verifyPin)`
directly, supply a digit from 0 to 9. The controller keeps the callback from
the first accepted digit until the entry is cleared, emptied or submitted.

During submission the controller wipes its buffer before calling the handler.
When the handler finishes, the count resets to zero. A manual lock or active
capture keeps input locked. Clearing the entry cannot cancel a verification
request your app has already sent.

### Choose when to clear a partial PIN

Set `lifecycleClearPolicy` on `SecureScrambleKeypad`. The widget forwards
app lifecycle changes to the controller automatically.

| `KeypadLifecycleClearPolicy` | States that clear the entry |
| --- | --- |
| `onBackground` (default) | `hidden`, `paused`, `detached` |
| `onInactive` | All of the above, plus `inactive` |
| `none` | No lifecycle state clears the entry. |

For example, if the app goes from `inactive` straight back to `resumed`,
the default policy preserves a partial entry. Choose `onInactive` to discard
it on that interruption. An active capture signal clears the PIN under every
policy, including `none`.

## Security model

Shuffling makes a series of tap positions harder to interpret without seeing
the layout. Someone who can see both the digits and the taps may still learn
the PIN. An external camera can also record both.

| Risk | Default behavior | What to consider |
| --- | --- | --- |
| Repeated taps reveal a pattern | The layout stays fixed during entry. | Enable per-digit shuffling if the layout should change between taps. |
| A highlighted key reveals a digit | Visual feedback is off for the default keys. | Review any visual effects in custom keys. |
| Accessibility services read digit labels | Digit buttons share the label `Keypad key`. | Screen reader users cannot identify digits by that label. Setting `maskSemantics` to `false` exposes the default digit labels. |
| A partial PIN survives an interruption | The controller clears it when the app enters the background. | Use `KeypadLifecycleClearPolicy.onInactive` to clear it as soon as the app becomes inactive. |

### Screen capture

`enablePlatformSecurity` defaults to `true`. When the keypad receives an active
capture signal, it clears the partial PIN, locks input and replaces the keys
with a privacy shield. **The shield covers only the keypad.** Your app must
separately protect nearby content such as account details or transfer amounts.

#### Android

The plugin applies [`FLAG_SECURE`](https://developer.android.com/reference/android/view/WindowManager.LayoutParams#FLAG_SECURE)
to the host Activity's window to keep its contents out of screenshots and
off non-secure displays. If the window already had this flag, the plugin
preserves it when releasing protection.

On Android 15 (API 35) and later, the plugin also uses a
[recording callback](https://developer.android.com/reference/android/view/WindowManager#addScreenRecordingCallback(java.util.concurrent.Executor,java.util.function.Consumer))
to detect when the app is visible in a recording. The plugin manifest declares
`DETECT_SCREEN_RECORDING`. On earlier versions, or if the host removes that
permission, window protection remains available but this callback cannot
trigger the keypad shield.

#### iOS

The plugin adds a blur overlay to the active window when the app resigns
active to obscure the app switcher preview. It also monitors
[active screen capture](https://developer.apple.com/documentation/swiftui/protecting-sensitive-content-when-screen-sharing),
including recording and mirroring.

**The plugin does not block iOS screenshots.** Capture detection is reactive.
Frames may be visible before the app receives and handles a capture signal.

### Handling completed PINs

The controller overwrites its mutable digit buffer on clearing, submission
and disposal. The `onCompleted` callback receives an immutable Dart `String`.
The controller cannot erase that string or copies made by your app.

Keep PINs out of logs, analytics and crash reports. Your app handles
authentication, retry limits and transaction authorization. The example
uses a fixed demo PIN solely to illustrate navigation and retry behavior.

## Verification status

Automated tests cover PIN entry, simulated capture events and both example
flows. The iOS Simulator test checks that the native capture query returns a
Boolean. **Physical-device verification is pending** for Android window
protection, iOS app switcher blur and recording transitions on both platforms.
