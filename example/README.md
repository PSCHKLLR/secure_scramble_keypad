# secure_scramble_keypad_example

Run PIN login and transaction approval against the local plugin in the parent
directory. Use dummy digits only. Both flows check the PIN locally and send
no payment.

## Run the app

Use Flutter 3.47.9 for the committed lockfile. Follow the
[Android or iOS setup](../README.md#platform-requirements-and-integration)
first. Start an Android emulator (API 24+) or an iOS Simulator (iOS 15+ on a
Mac with Xcode), or connect a configured device. From a clean checkout at the
repository root, run the following commands.

```sh
cd example
flutter pub get --enforce-lockfile
flutter devices
flutter run
```

If Flutter lists multiple targets, select your mobile device or use
`flutter run -d DEVICE_ID` with the ID from `flutter devices`. Stop and
rebuild the app after changing native settings.

## Try both flows

Watch the labels as you enter digits. Both demos reshuffle after each
accepted digit. The package default keeps the initial layout during entry.

1. Open **PIN login** and enter `111111`. The dots clear and you should see
   “Incorrect PIN. Please try again.”
2. Enter `123456`. The app returns home and shows “Demo login successful”.
3. Open **Transaction approval**, review the simulated RM 250.00 transfer,
   and enter `123456`. The sheet closes and shows “Demo transaction approved”.
4. Reopen the sheet, enter two digits and tap **Cancel**. Open it again to
   check that all six dots are empty.

A successful walkthrough checks the UI. It cannot establish screenshot or
recording protection. Review the [test evidence](../README.md#verification-status)
and [physical device checklist](../doc/physical_device_verification.md).
Physical iOS verification is outstanding. iOS cannot block screenshots.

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
