# secure_scramble_keypad

A Flutter PIN keypad with randomized digits, configurable input clearing
and native screen privacy controls on Android and iOS.

> **1.2.0 — keyboard access and localized keypad semantics.** Stable versioning does not certify
> the native privacy controls or imply a security audit. Physical-device
> verification is incomplete (especially on iOS). Do not rely on the native
> privacy controls for production security until verified on your target devices.

[Quick start](#quick-start) · [Install](#installation) · [Platform setup](#platform-requirements-and-integration) · [Basic usage](#basic-usage) · [Demos](#demos) · [Controller](#controller-and-lifecycle) · [Builders](#customization-and-builders) · [Security model](#security-model)

## Quick start

Use Flutter 3.27.0+ with Dart `>=3.6.0 <4.0.0`. Check the
[Android build tools](#android-setup) (API 24+, SDK Platform 36, JDK 17)
or [iOS deployment target](#ios-setup) (15.0+) before installing.

From your app directory, add
[secure_scramble_keypad](https://pub.dev/packages/secure_scramble_keypad)
version 1.2.0 once it is listed, and rebuild the app to register the native
plugin. Before publication, use a local checkout or the current hosted version.

```sh
flutter pub add 'secure_scramble_keypad:^1.2.0'
```

Pass a controller owned by the screen and a stable verification callback
to this widget. The controller sets the PIN length. Return the verification
future to keep input locked until the check finishes.

```dart
import 'package:flutter/widgets.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';

/// Builds the keypad for a controller owned by the enclosing screen.
Widget buildPinPad(KeypadController entry, Future<void> Function(String) verify) {
  return SizedBox(
    width: 320,
    child: SecureScrambleKeypad(controller: entry, onCompleted: verify),
  );
}
```

The initial layout stays fixed during entry by default. See the
[complete widget](#basic-usage) for controller creation, disposal and
per-digit shuffling, or [manage an entry](#manage-an-entry) to clear or
reshuffle manually.

## Demos

The keys move after each digit you enter. Watch the progress dots reset
after a failed login and the transaction sheet close after approval.

| [PIN login](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/trunk/example/lib/screen/pin_login_screen.dart) | [Transaction approval](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/trunk/example/lib/screen/transaction_approval_sheet.dart) |
| :---: | :---: |
| ![A rejected PIN clears the six dots. A second attempt succeeds.](https://raw.githubusercontent.com/PSCHKLLR/secure_scramble_keypad/c6fde79ad3224a46a7ea342feb7316f9c3d486e8/doc/demo/login.gif) | ![A fictional RM 250 transfer is approved after six digits.](https://raw.githubusercontent.com/PSCHKLLR/secure_scramble_keypad/c6fde79ad3224a46a7ea342feb7316f9c3d486e8/doc/demo/approval.gif) |

To try either flow, run these commands from the repository root with an
Android emulator or iOS Simulator running. Use Flutter 3.47.9 for the
example lockfile. See the [example guide](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/trunk/example/README.md)
for SDK setup, device selection and both walkthroughs.

```sh
cd example
flutter pub get --enforce-lockfile
flutter run
```

In the checkout, **Announce digits** starts off. Turn it on before opening
either demo to let a screen reader identify each key. People nearby may hear
your selections. Progress reports only the count. See the [screen reader
checks](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/trunk/example/README.md#screen-reader-checks).

Use the demo PIN `123456`. Try `111111` first to see the retry behavior.
The example checks the PIN locally and sends no payment. These iOS Simulator
recordings demonstrate the UI. See [verification status](#verification-status)
for the limits of the device testing.

At larger text sizes, the retry message wraps above the keypad. Scroll to
reach the keys and enter a digit to clear the message.

## Features

- Choose the PIN length, clear an entry, or lock input with `KeypadController`.
- Shuffle the digits at startup with `Random.secure()`. Enable
  `scrambleAfterEveryTap` to reshuffle after each accepted digit.
- Customize digit keys, backspace, the extra action and the capture shield
  without requiring Material or Cupertino widgets.
- Configure haptics, visual tap feedback and when the app clears a partial PIN.

## Installation

For a hosted dependency, add this entry under `dependencies` in your
app's `pubspec.yaml` if you did not use `flutter pub add` above.

```yaml
dependencies:
  secure_scramble_keypad: ^1.2.0
```

### Install from a checkout

Place `secure_scramble_keypad/` beside your Flutter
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

## Platform requirements and integration

Flutter registers the native plugin on Android and iOS. The keypad enables
platform protection by default. On other platforms, the package provides no
native screen protection or capture monitoring.

### Android setup

- **App minimum.** Check `defaultConfig` in `android/app/build.gradle.kts` or
  `android/app/build.gradle`. If the resolved `minSdk` is below 24, raise it to
  24 or higher. Keep a higher minimum if your app already requires one.
- **Build tools.** The [plugin module](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/trunk/android/build.gradle.kts) compiles
  against Android SDK Platform 36 and targets Java and Kotlin bytecode
  version 17. Install SDK Platform 36 and JDK 17 on your build machine. Use
  a host app with Android Gradle Plugin 8.9.1 or newer (see the [Android
  build-tool compatibility table](https://developer.android.com/build/releases/about-agp))
  and compatible Gradle and Kotlin versions. The stock Flutter 3.27.0
  Android template uses AGP 8.1.0, which is not supported for compileSdk 36;
  upgrade the Android host build tools if using that Flutter SDK. The native
  compatibility workflow passed at the floor SDK with AGP 8.10.1, Gradle 8.11.1,
  and Kotlin 2.2.21. Devices can still run the plugin from API 24.
- **Recording detection.** The [plugin manifest](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/trunk/android/src/main/AndroidManifest.xml)
  declares [`android.permission.DETECT_SCREEN_RECORDING`](https://developer.android.com/reference/android/Manifest.permission#DETECT_SCREEN_RECORDING).
  Android classifies it as a normal permission, so there is no runtime
  permission prompt. If you customize manifest merging, check that the
  permission is present in the app's merged manifest.

The plugin uses the attached Activity's window for protection. The recording
callback requires Android 15 (API 35) or later. On an older device a capture
query returns `false` even if recording is underway.

### iOS setup

Set the Runner target's minimum deployment to iOS 15.0 or later in Xcode.
Keep the same minimum across build configurations. Use the dependency
manager configured for your Flutter app.

- **Swift Package Manager.** Let Flutter integrate the plugin through its
  [Swift package](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/trunk/ios/secure_scramble_keypad/Package.swift). It references
  Flutter's generated `FlutterFramework` dependency. Follow Flutter's
  [Swift Package Manager guide](https://docs.flutter.dev/packages-and-plugins/swift-package-manager/for-app-developers)
  if your host project needs migration.
- **CocoaPods.** Match the deployment target in `ios/Podfile`, for example
  `platform :ios, '15.0'`. Run `pod install` from the app's `ios/` directory
  after changing the target. Open `Runner.xcworkspace` when building in
  Xcode. Flutter picks up the [podspec](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/trunk/ios/secure_scramble_keypad.podspec)
  from the plugin dependency.

Both integrations package the same Swift source and `PrivacyInfo.xcprivacy`.
Avoid adding a second copy of the plugin manually.

### Test on an iPhone Simulator

On a Mac with Flutter, Xcode, CocoaPods, Python 3 and an installed iPhone
simulator, run this command from the repository root with screen capture off.

```sh
bash tool/test_iphone_simulator.sh
```

The [test script](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/trunk/tool/test_iphone_simulator.sh)
selects an iPhone on the newest available iOS runtime, boots it if needed
and runs the native Swift tests and Flutter integration tests. It shuts down
only a simulator it started. The [native example workflow](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/workflows/native_example.yml)
uses the same script to boot an iPhone, then runs both suites in separate
steps in the Flutter 3.50.0 CocoaPods job.

## Basic usage

Add this widget to your app and place `PinEntry(onSubmit: verifyPin)` in a
screen. Supply your own `Future<void> verifyPin(String pin)` method to verify
the PIN and handle the result.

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

The sixth digit triggers `onCompleted`. Keep the PIN as a string to preserve
leading zeros. Return the verification future so input stays locked until
it completes. Your app decides whether to accept the PIN and what to show next.

Keep the controller and callback stable across rebuilds. See
[ownership and disposal](#controller-and-lifecycle),
[clearing and reshuffling](#manage-an-entry),
[lifecycle policies](#choose-when-to-clear-a-partial-pin) and
[custom builders](#customization-and-builders).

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

## Customization and builders

You can override each part of the keypad independently. Omit a builder to
keep its default. The grid has three columns and four rows. The last row
holds the optional action, the last shuffled digit and backspace in reading
order. Backspace is at the trailing edge, on the right in LTR and the left
in RTL.

| Builder | What it receives | How to use it |
| --- | --- | --- |
| `keyBuilder` | `context, digit, onTap, isLocked` | Display the supplied digit. Disable taps when `isLocked` is true. |
| `backspaceBuilder` | `context, onTap` | Pass the nullable callback through. It is null when there is nothing to delete or input is disabled. |
| `leftActionBuilder` | `context` | Supply your own action and decide when to enable it. The slot is empty by default. |
| `screenCapturedBuilder` | `context` | Replace the entire grid with a message while capture is active. Keep sensitive details out of this message. |
| `protectionErrorBuilder` | `context, retry` | Replace the failure message and Retry button. Connect your action to the supplied callback. |

### Style the keys

Built-in keys have transparent backgrounds. The default foreground
(#111827) assumes a light surface. On a black surface, set the label
color for digits and enabled Backspace with a single option.

```dart
ColoredBox(
  color: const Color(0xFF000000),
  child: SecureScrambleKeypad(
    controller: _controller,
    onCompleted: widget.onSubmit,
    keyForegroundColor: const Color(0xFFFFFFFF),
  ),
)
```

Choose a color with at least 4.5:1 contrast against the actual surface.
Disabled Backspace keeps its muted color. Custom builders control their own
labels and backgrounds.

Add this helper inside `_PinEntryState`. It uses the existing Flutter widgets
import. A null callback disables the gesture and dims the label.

```dart
Widget _key(String label, VoidCallback? onTap) {
  return GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFEAF0F6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            fontSize: 18,
            color: onTap == null
                ? const Color(0xFF64748B)
                : const Color(0xFF172033),
            decoration: TextDecoration.none,
          ),
        ),
      ),
    ),
  );
}
```

### Connect the builders

In `_buildKeypad()` above, replace the `SecureScrambleKeypad(...)` child with
`_buildCustomKeys()`. Keep the progress display in place. Add this method
beside `_key` in the same state class.

```dart
Widget _buildCustomKeys() {
  return SecureScrambleKeypad(
    controller: _controller,
    onCompleted: widget.onSubmit,
    scrambleAfterEveryTap: true,
    lifecycleClearPolicy: KeypadLifecycleClearPolicy.onInactive,
    spacing: 12,
    childAspectRatio: 1.4,
    keyBuilder: (context, digit, onTap, isLocked) {
      return _key('$digit', isLocked ? null : onTap);
    },
    backspaceBuilder: (context, onTap) => _key('Delete', onTap),
    leftActionBuilder: (context) {
      final state = _controller.value;
      final canClear = !state.isLocked && state.enteredLength > 0;
      return Semantics(
        button: true,
        enabled: canClear,
        child: _key('Clear', canClear ? _controller.clear : null),
      );
    },
    screenCapturedBuilder: (context) => const Center(
      child: Text('Screen capture detected. PIN entry hidden.'),
    ),
  );
}
```

Use the current digit and backspace callbacks on every rebuild. They enforce
the keypad's input checks and handle haptics. Calling `addDigit` or
`backspace` yourself would bypass those widget checks. The Clear action has
its own guard because `clear()` also works while locked.

- **Layout.** `spacing` sets both gaps in logical pixels (default 8).
  `childAspectRatio` is cell width divided by height (default 1). A value of
  1.4 makes the cells shorter at the same width. For a keypad of width
  `w` and spacing `s`, each key is `(w - 2 * s) / 3` wide. Divide that
  width by `childAspectRatio` for the key height. All four rows need
  `4 * keyHeight + 3 * s` logical pixels (about 430 at width 320 with
  the defaults). Aim for targets at least 48 × 48 logical pixels.
  In a shorter panel the grid scrolls vertically without shrinking the keys.
  Inside a vertical `SingleChildScrollView`, the grid takes its full height
  and the parent handles scrolling.
- **Feedback.** `enableHaptics` defaults to true. Custom digit keys control
  their own visual feedback. This example adds no tap highlight.
- **Keyboard.** Tab and Shift+Tab move through enabled built-in
  keys in reading order. A blue outline marks focus. Press Enter or Space to
  activate the focused key once. Holding a key does not repeat input. There
  are no direct digit shortcuts. If a shuffle changes the focused digit in
  its cell, use Tab to select a key again. Custom builders manage their own
  focus, shortcuts and visual indicators.
- **Accessibility.** With `maskSemantics` enabled, the keypad replaces custom
  digit semantics with the label `Keypad key`. If you turn masking off, supply
  accessible digit controls. The spoken delete label defaults to `Backspace`.
  Set `backspaceSemanticsLabel` from your app's translations,
  for example `backspaceSemanticsLabel: 'Borrar'`. This applies to both
  built-in and custom delete buttons. The keypad announces one label and
  leaves the visible symbol or builder text unchanged.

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

If you turn off `enablePlatformSecurity` while the keypad is monitoring an
active capture, it keeps the shield and listener until capture ends, even if
you replace the controller. The mounted keypad owns that capture session; it
clears and locks a replacement controller and releases only its own lock on
the departing controller. Independent capture, manual and submission locks
remain in effect. A direct call to `handleScreenCaptureChanged(false)` cannot
release the mounted keypad's capture lock. If monitoring fails or your
platform only supports queries, the shield remains while protection is off;
re-enable protection for a fresh check. Disposing the keypad releases its
session, but not independent capture or other locks.

**Recovering from a protection error.** With platform security
enabled, the keypad hides the grid during setup and the initial capture check.
If setup or the query throws, or monitoring reports an error or ends
unexpectedly, the keypad clears the partial entry and announces “Keypad
protection unavailable.” It displays a **Retry** button instead of the keys.
The button supports touch, assistive activation, Enter and Space.

The keypad checks native status before showing the grid. An inactive,
pending or unavailable mobile integration shows the recovery action.
Android can still accept input with `windowOnly` protection.

Retry repeats a failed or inactive request. Otherwise it reconnects
monitoring while retaining the current request. The grid stays hidden
until a fresh check succeeds. A positive result shows the capture shield.
Existing manual and submission locks still apply.

To customize recovery, provide a `protectionErrorBuilder` that takes a build
context and a `retry` callback.
Return an accessible message and an action that calls `retry`. The keypad
wraps the result in a live region. The builder receives no PIN or platform
exception. Use `screenCapturedBuilder` for confirmed capture.

**Checking native protection.** After requesting protection,
read `await SecureScrambleKeypadPlatform.instance.getScreenProtectionStatus()`.
This snapshot leaves the native request count unchanged. Pass
`requireMonitoring: true` after subscribing to require an active native
listener as well.

| `ScreenProtectionStatus` | Meaning |
| --- | --- |
| `operational` | Window protection is active and the current capture reading is negative. |
| `captured` | The platform reports capture during protection. |
| `windowOnly` | Android's secure window flag is set but recording detection is unavailable. |
| `inactive` | No protection request is active. |
| `pending` | The host window is not ready. |
| `unavailable` | The mobile integration could not confirm protection or a required listener. |
| `unsupported` | The default adapter provides no native protection on this target. |

Rebuild the Android or iOS app with the matching native plugin when upgrading.
Direct calls to `enableScreenProtection()` now throw `MissingPluginException`
for missing mobile registration. Pair each successful enable with a disable.
Web and desktop keep the no-op fallback. The existing `isScreenCaptured()`
query can still return `false` when the signal is unavailable. Custom platforms
that extend the interface inherit a nullable status method. A `null` result
means the implementation only supports the legacy query.

The example app's **Capture diagnostics** screen starts with an unknown
reading. It shows the source and local time of each reading. A one-time
query is a snapshot. Only a reading from active monitoring is shown as live.
See the [example guide](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/trunk/example/README.md#capture-diagnostics)
for how to interpret stopped or failed monitoring.

If you monitor capture directly through the default platform adapter, read
`onScreenCaptureChanged` again after the stream ends. The adapter shares one
live stream across listeners and creates a new one after termination.

#### Android

The plugin applies [`FLAG_SECURE`](https://developer.android.com/reference/android/view/WindowManager.LayoutParams#FLAG_SECURE)
to the host Activity's window to keep its contents out of screenshots and
off non-secure displays. If the window already had this flag, the plugin
preserves it when releasing protection.

**Overlays from other apps.** `FLAG_SECURE` controls screen capture.
The plugin leaves the host's [overlay policy](https://developer.android.com/security/fraud-prevention/activities)
unchanged. If your app needs to hide non-system overlays on Android 12
(API 31) or later, declare `android.permission.HIDE_OVERLAY_WINDOWS` in the
app manifest and call [`Window.setHideOverlayWindows(true)`](https://developer.android.com/reference/android/view/Window#setHideOverlayWindows(boolean))
on the host window. This affects every route in that window. Restore the
prior policy after the last protected route closes. Test your supported assistive
tools with the policy enabled and disabled.

On Android 15 (API 35) and later, the plugin also uses a
[recording callback](https://developer.android.com/reference/android/view/WindowManager#addScreenRecordingCallback(java.util.concurrent.Executor,%20java.util.function.Consumer%3Cjava.lang.Integer%3E))
to detect when the app is visible in a recording. The plugin manifest declares
`DETECT_SCREEN_RECORDING`. On earlier versions, or if the host removes that
permission, window protection remains available but this callback cannot
trigger the keypad shield.

#### iOS

**Host window ownership.** For independent windows, give each
Flutter view its own engine. Sharing an engine across simultaneous views
is unsupported. On older Flutter SDKs
without a registrar view controller, keep the Flutter controller in the
window's root, child or presented controller hierarchy.

When the Flutter view's scene resigns active, the plugin blurs that view's
window for the app switcher. Focus changes in other windows leave ownership
unchanged. The plugin checks the same scene for
[active screen capture](https://developer.apple.com/documentation/swiftui/protecting-sensitive-content-when-screen-sharing),
including recording and mirroring. On iOS 15–16 and when the scene signal is
unspecified, the reading applies to the whole screen hosting that window.

While the view is unattached, blur waits for a host and the stream emits
no reading. A direct `isScreenCaptured()` call can throw a `PlatformException`
with code `host_unavailable`. Attach the Flutter view before querying or
use **Retry** on the keypad after attachment.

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

### Verified consumer compatibility

| Flutter SDK | Android debug APK | iOS CocoaPods Simulator | iOS SwiftPM Simulator |
| --- | --- | --- | --- |
| 3.27.0 (Dart 3.6.0) | Passed with the upgraded Android toolchain | Passed | Not tested |
| 3.50.0 | Passed | Passed | Passed |

The [minimum SDK workflow](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50426337259)
passed 187 Dart tests in an isolated consumer. The [native build workflow](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50428864000)
passed all five builds. Later [native compatibility checks for #39](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/51967323269) also passed the five supported lanes. These checks establish build and package compatibility,
not runtime security behavior on physical devices or compatibility of the
newer development and example dependencies with the minimum Flutter SDK.

### Example tests

**iPhone 17 Pro Simulator, iOS 26.5.** The following checks passed locally
on the [reviewed checkout](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/c6fde79ad3224a46a7ea342feb7316f9c3d486e8/tool/test_iphone_simulator.sh) with Flutter 3.50.0 and CocoaPods.
[Run the simulator tests](#test-on-an-iphone-simulator).

| Suite | Result | What it checks |
| --- | --- | --- |
| [Flutter integration](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/trunk/example/integration_test/plugin_integration_test.dart) | 4/4 passed | Native protection cycle, idle capture query and resubscription, login retry after a wrong PIN, and clearing a partial PIN on cancellation before approving a demo transaction. |
| [Native Swift lifecycle](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/trunk/example/ios/RunnerTests/RunnerTests.swift) | 8/8 passed | Protection status before attachment, registration, engine teardown, reference counting and re-enabling, capture resubscription, unattached engines, host changes with simulated scenes and lookup across two Flutter engines. |

**Physical iOS devices.** A release-mode iPhone 11 (iOS 26.6) fixture at the
v1.2.0 preparation commit `7d3ca575` verified actual app-switcher blur,
real recording query and subscription transitions, capture shield, PIN
clearing, input blocking and recovery. A normal screenshot remained visible,
as expected on iOS. See the [physical iPhone evidence](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/trunk/doc/verification/ios26_6_2026-12-29.md).
Mirroring, recorded-frame/transition exposure, older iOS 15–16 capture and
simultaneously active scenes remain unverified. These observations do not
qualify every device or later candidate.

**Android hardware.** The maintainer reported normal example behavior on a
Galaxy A16 5G (Android 16 / API 36). Direct native tests passed for existing
host protection, reference counting, Activity recreation with manually driven
plugin callbacks, and protection without the recording permission. Follow-up
release-mode tests on a Galaxy A16 (Android 17 / API 37) exercised actual
Flutter engine reattachment, active single-app capture and recovery. The
permission-omitted regression retest on [commit 3c81b03](https://github.com/PSCHKLLR/secure_scramble_keypad/pull/39#issuecomment-8096574139)
passed 35 native fixture assertions and 10 sampled screenshots, as well as
fresh repeated queries during active app-only sharing. These are scoped
results on earlier commits, not exhaustive frame or target-device guarantees.
Physical API 24–34 and host overlay checks remain outstanding. For older devices, see [#12](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/12).

Do not rely on the native privacy controls for production security until you
have verified the relevant behavior on your target devices.
See the [physical-device verification checklist](doc/physical_device_verification.md)
for reproducible test cases and evidence requirements.

## Maintainer releases

Follow the [release checklist](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/trunk/doc/stable_release_checklist.md)
for validation, approval and recovery. Manual runs validate only. After setup,
an approved version tag on `main` starts publication and verification of the
pub.dev archive and its SHA-256 file on GitHub Releases.
