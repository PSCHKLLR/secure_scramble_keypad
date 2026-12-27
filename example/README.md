# secure_scramble_keypad_example

Demonstrates how to use the secure_scramble_keypad plugin.

## Reproducible dependencies

Flutter **3.47.9** (Dart 3.13.7) is the canonical SDK for this example's
committed `pubspec.lock`. Use that exact Flutter version from a clean checkout:

```sh
cd example
flutter pub get --enforce-lockfile
git diff --exit-code -- pubspec.lock
```

If the dependency manifest intentionally changes, regenerate the lockfile with
Flutter 3.47.9 and review the resulting diff before committing it. Do not
commit lockfile rewrites produced by other Flutter versions. CI enforces the
canonical lock before ordinary dependency resolution, then checks that the
lockfile stayed unchanged throughout the job. Other SDK lanes (currently
Flutter 3.50.0) resolve their own SDK-pinned dependencies for compatibility;
they are not expected to reproduce the canonical lockfile. This does not
change the package's supported Flutter/Dart versions.

## Screen reader checks

**Announce digits** starts off each time the app starts. It applies to both
demos until you change it on the home screen. Turning it on exposes the digit
labels to accessibility services. People nearby may hear your selections.
Use only dummy data, and consider headphones.

Run these checks separately with TalkBack on Android and VoiceOver on iOS.
Record the device, OS, screen reader and outcome for each flow.

1. With the switch off, open **PIN login**. Explore the keys and check that
   the digit buttons share the label “Keypad key”.
2. Return home, turn on **Announce digits** and reopen the demo. Find and
   activate a digit. Explore the shuffled keys again and check that the
   spoken labels match the new positions. Check that **PIN entry** gives
   only the count. Try Backspace and complete the demo with `123456`.
3. On a device reporting active capture, check that the shield replaces the
   keys and that no digit actions remain. End capture and check that
   progress resets and the chosen labels return.
4. Repeat both modes in **Transaction approval**. Turn the switch off when
   done. Record any unavailable capture or device checks as unverified.

## Capture diagnostics

Open **Capture diagnostics** to check the capture signal without enabling
window protection. The screen starts with **Capture: unknown**.

- **Query capture** takes a snapshot. **Last observed** shows its value,
  source and local timestamp. A delayed query cannot overwrite a newer event.
- **Start listening** waits for a fresh stream event before displaying a live
  reading. If monitoring ends or fails, start it again to reconnect.
- **Stop listening** keeps earlier observations in the log. Check the
  monitoring state and timestamp before using a reading in a device report.

A false reading can also mean that the recording signal is unavailable.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
