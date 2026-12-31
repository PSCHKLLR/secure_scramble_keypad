## Unreleased

- Remove the `Unreleased` heading from release candidates and reject it during release validation; keep it for development changes.

## 1.2.0

### Added

- Navigate enabled built-in keys with Tab and Shift+Tab. A visible outline marks focus. Enter and Space activate the focused key once per press ([#25](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/25)).
- Localize the spoken label for built-in and custom delete buttons with `backspaceSemanticsLabel`. The default remains `Backspace` ([#27](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/27)).
- Turn on **Announce digits** before either demo to let screen readers identify shuffled keys. Labels stay masked by default, and progress announces only the digit count ([#16](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/16)).

### Fixed

- On Android, coordinate window protection across plugin instances so the remaining owner keeps the window protected, with the original host flag restored after the final release ([#55](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/55)).
- Let retry messages wrap above the keypad at large text sizes in both demos. The next digit clears the message and restores the original spacing ([#24](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/24)).
- Preserve the mounted keypad's capture shield during controller changes and protection opt-out; retain independent input locks ([#56](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/56)).

### Documentation

- Record physical iPhone 11 release-mode app-switcher, recording, capture-shield and screenshot observations; retain explicit legacy iOS, mirroring and multi-scene verification limitations ([#11](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/11), [#13](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/13)).
- Add a tested quick start, setup instructions and walkthroughs for both demos. Clarify platform requirements and distinguish simulator results from physical device checks ([#4](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/4)).
- Record the verified publication of v1.1.0 ([PR #46](https://github.com/PSCHKLLR/secure_scramble_keypad/pull/46)).

### Maintenance

- Add a release workflow that validates the package, publishes approved tags to pub.dev and verifies the archive and checksum before publishing a GitHub Release ([#6](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/6)).
- Require a changelog update in every pull request and document how to prepare release notes in `AGENTS.md`.

**Compatibility and verification:** Flutter 3.27 / Dart 3.6, Android API 24 and iOS 15 remain the declared floors. Existing PIN APIs and default digit masking are unchanged. Release-mode physical iPhone 11 (iOS 26.6) observations cover app-switcher blur, real recording detection, shield/input clearing and recovery, and the expected screenshot limitation. Physical mirroring, recorded-frame review, older iOS 15–16 capture and simultaneous-scene verification remain outstanding; previous Android hardware evidence applies only to the tested commits and devices. iOS screenshots cannot be blocked, capture detection is reactive, and stable versioning is not a security certification.

## 1.1.0

- On Android, avoid recording callback registration without `DETECT_SCREEN_RECORDING` and tolerate permission denial during cleanup. Repeated capture queries safely fall back when optional recording detection is unavailable, without changing window protection ([#37](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/37)).

- Bind iOS blur and capture monitoring to the Flutter host window and scene. An unattached view can return `host_unavailable` on a capture query. Retry after attachment ([#11](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/11)).

- Show an accessible message and Retry button when keypad protection setup, capture queries or monitoring fail. Customize the recovery UI with `protectionErrorBuilder`. The default platform adapter renews a terminated capture stream on the next request ([#9](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/9)).

- Add `ScreenProtectionStatus` and `getScreenProtectionStatus()`. The keypad checks mobile protection before showing the grid and accepts Android window-only protection. Missing mobile registration now throws during enable. Rebuild mobile apps with the matching native plugin ([#10](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/10)).

- Keep all keypad rows reachable by scrolling in bounded short viewports, without shrinking keys or introducing scrolling in normal-height layouts ([#22](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/22)).
- Add `keyForegroundColor` for built-in digit and enabled Backspace labels so apps can choose readable contrast on dark surfaces. Existing default styling and custom builders are unchanged ([#23](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/23)).
- Improve example capture diagnostics to distinguish unknown, live and last-observed readings and display their source and timestamp ([#14](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/14)).
- Run the native plugin integration tests on Android and iOS in CI and enforce the example lockfile on its canonical Flutter 3.47.9 SDK without constraining consumer SDK compatibility ([#15](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/15), [#26](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/26)).

**Compatibility and verification:** The declared SDK floors remain Flutter 3.27 / Dart 3.6, Android API 24 and iOS 15. Rebuild mobile apps when upgrading; missing native registration now fails explicitly during protection enable. Android API 37 physical results on earlier implementation commits include active capture and reattachment, but do not qualify every target device; physical earlier Android and iOS verification remain limited. iOS screenshots cannot be blocked, capture detection is reactive, and stable versioning is not security certification.

## 1.0.1

- Cancel held digit and backspace presses when the controller, completion handler, entry or displayed digit changes. Unrelated rebuilds still accept the original press ([#7](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/7)).
- Keep the capture shield and listener active when protection is switched off during detected capture. Once capture ends, release protection and preserve any manual or pending submission lock ([#8](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/8)).

## 1.0.0

First stable public API version of the keypad. The implementation and public API are unchanged from `0.1.0-beta.1`; the Dart, Android and CocoaPods package versions and example dependency metadata are aligned.

- Includes the configurable randomized PIN controller, headless widgets, lifecycle clearing, customization, and Android/iOS native privacy integrations introduced in the beta.
- Documents physical Android API 36 fixture results and provides reproducible verification instructions.
- Retains the declared Flutter/Dart and native build compatibility ranges from the beta.

**Security verification scope:** Stable versioning is not a security certification. Full Android embedding lifecycle, live recording, older Android hardware, and physical iOS capture and blur verification remain incomplete. iOS screenshots cannot be blocked, capture detection is reactive, and authentication/completed PIN handling is the host application's responsibility. Verify native privacy behavior on the target devices before production reliance.

## 0.1.0-beta.1

> Initial public prerelease candidate for evaluation and feedback. Physical-device security verification remains incomplete; do not rely on its native privacy controls for production security until verified on your target devices.

### Added

- Secure randomized numeric keypad using `Random.secure()`.
- Optional reshuffling after each accepted digit.
- Configurable PIN length, entry clearing, errors and input locking.
- Mutable PIN buffer with explicit overwriting on clearing, submission and disposal.
- Configurable lifecycle clearing policies.
- Headless keypad widgets without Material or Cupertino dependencies.
- Customizable digit keys, backspace, extra action and capture shield.
- Configurable haptic feedback, visual feedback and accessibility masking.
- Example PIN login and transaction approval flows.

### Platform security

- Reference-counted Android window protection using `FLAG_SECURE`, preserving the host's pre-existing flag.
- Android 15+ screen recording detection when the required permission is available.
- iOS app-switcher privacy blur and active screen recording or mirroring detection.
- Partial PIN clearing and input locking when active capture is detected.

### Known limitations

- iOS screenshots cannot be blocked by this plugin.
- Capture detection is reactive; frames may be visible before the capture signal arrives.
- The maintainer reported successful normal Android example testing on Galaxy A16 5G (Android 16 / API 36). Direct native API 36 host-flag/reference-count, manually driven recreation and permission-omitted fixtures passed. Full Flutter embedding/lifecycle, live capture/older OS paths and physical iOS blur and capture checks remain outstanding.
- Completed PIN strings and authentication remain the responsibility of the consuming application.
