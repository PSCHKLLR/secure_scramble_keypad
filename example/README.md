# secure_scramble_keypad_example

Demonstrates how to use the secure_scramble_keypad plugin.

## Retry at large text sizes

On a narrow screen, try both PIN login and transaction approval at normal
and double text size. Enter `111111` and scroll to read the full retry
message. Check that the keypad sits below it. Enter another digit and
check that the message clears and the original spacing returns.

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
