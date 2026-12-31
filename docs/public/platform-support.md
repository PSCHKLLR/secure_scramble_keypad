---
title: Platform support and privacy limitations
description: Native screen privacy capabilities, verification scope and remaining gaps.
---

## Screen privacy

**Version 1.2.0.** Stable API versioning does not establish security certification or production readiness.

Platform protection is enabled by default. The grid stays hidden during setup and the initial capture query. An active reported capture clears the partial PIN, locks input and replaces the keypad with a shield. Surrounding content is the host application's responsibility.

If setup or the query throws, or monitoring fails or ends unexpectedly, the keypad clears the partial entry and shows an accessible error with a Retry button. The keypad also shows Retry for inactive, pending or unavailable mobile protection. Retry requests protection again if the previous request failed or is no longer active. Otherwise it keeps the request and checks monitoring and capture again. Android window-only protection still allows entry. Use `protectionErrorBuilder` for a custom message and retry action. The builder receives only the context and callback.

**Native status.** After enabling protection, call `SecureScrambleKeypadPlatform.instance.getScreenProtectionStatus()` to distinguish a negative capture reading (`operational`) from detected capture (`captured`), Android protection without a recording signal (`windowOnly`), an unattached host (`pending`), an absent request (`inactive`), a failed check (`unavailable`) or an unsupported platform (`unsupported`). Pass `requireMonitoring: true` to check the native listener after subscribing.

Rebuild mobile apps with the matching native plugin. Missing registration on Android or iOS now raises `MissingPluginException` during enable. The Boolean capture query keeps its previous fallback. Existing platform subclasses can inherit a null status and continue using that query.

| Capability | Android | iOS |
| --- | --- | --- |
| Native window protection | Requests reference-counted FLAG_SECURE, preserving a pre-existing host flag | App-switcher blur when the Flutter host scene resigns active |
| Recording detection | Android 15/API 35+ with DETECT_SCREEN_RECORDING permission | Active recording or mirroring detection |
| Screenshots | FLAG_SECURE requests exclusion from screenshots and non-secure displays | Cannot block screenshots |
| Older OS behavior | API 24–34 lacks the recording callback; a false query is not proof capture is absent | iOS 15–16 uses the legacy capture path |

Use one Flutter view per engine on iOS. For multiple windows, create a separate engine per Flutter view. Simultaneous views on one engine are unsupported. Older Flutter SDKs need a Flutter controller reachable from the window's root through child or presented controllers. The plugin follows the view's window and scene, even when another window has focus. The screen-level fallback on iOS 15–16 or when the scene trait is unspecified can cover multiple windows.

While unattached, the plugin waits to place blur and emit capture events. Direct queries can throw `PlatformException` with code `host_unavailable`. Retry after attachment.

Unsupported platforms do not provide native protection or capture monitoring. Capture detection is reactive; frames may be visible before the signal reaches the app. An external camera or an observer who sees both the layout and taps is outside these mechanisms.

If the default platform adapter’s capture stream ends, read `onScreenCaptureChanged` again to start a new session. Concurrent listeners share the live stream.

### Android window ownership

Each attached plugin instance has its own nested protection request count.
Instances sharing an Android window coordinate ownership on the platform
(main) thread: the window stays protected while any owner remains. The
final ordinary release restores the flag state observed before the first
owner acquired it. Independent windows have independent ownership.
During configuration-change detach, the departing instance relinquishes its
ownership record but keeps a retiring last-owner surface protected until
destruction; outstanding requests are applied to the recreated host.
Do not independently change the host's secure-window policy while a keypad
owns protection. Multi-engine behavior still needs target-device verification.

### Android overlays

The plugin requests `FLAG_SECURE` for capture protection. It does not request overlay suppression. A negative recording result tells you nothing about other apps drawing over the window.

On Android 12 (API 31) and later, hosts that need to hide non-system overlays can declare [`android.permission.HIDE_OVERLAY_WINDOWS`](https://developer.android.com/reference/android/Manifest.permission#HIDE_OVERLAY_WINDOWS) and call [`Window.setHideOverlayWindows(true)`](https://developer.android.com/reference/android/view/Window#setHideOverlayWindows(boolean)). The setting covers the entire window. Keep the host's prior policy when routes overlap or the Activity is recreated. This API is unavailable on older Android versions.

Check supported accessibility tools, focus and navigation with the policy on and off. Record device results separately from screenshot and recording checks.

## Verification scope

| Compatibility check | Verified scope |
| --- | --- |
| Flutter 3.27.0 / Dart 3.6.0 | Isolated consumer tests, Android build with upgraded toolchain, iOS CocoaPods Simulator build |
| Flutter 3.50.0 | Android build and iOS CocoaPods and SwiftPM Simulator builds |
| iOS Simulator | Eight Swift lifecycle tests covering protection status before attachment, registration, teardown, reference counting, capture subscriptions, unattached engines, simulated scene changes and two-engine lookup. Four Flutter integration tests cover the protection cycle, idle monitoring, login retry and cancellation before approval. |
| Physical Galaxy A16 5G, Android 16/API 36 | Maintainer-reported normal demo behavior; direct native fixture checks for host flag preservation, reference counting, Activity recreation with manual plugin callbacks, and permission-omitted protection |
| Physical iPhone 11, iOS 26.6 | Release-mode single-host fixture; app-switcher blur, recording transitions, capture shield and recovery, expected screenshot limitation; 53 successful assertions across initial and focused retry. |

Evidence: [minimum SDK checks](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50426337259), [native consumer builds](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50428864000), [earlier simulator run](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50454021112).

The [current simulator suite](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/c6fde79ad3224a46a7ea342feb7316f9c3d486e8/tool/test_iphone_simulator.sh) passed on an iPhone 17 Pro Simulator running iOS 26.5 with Flutter 3.50.0 and CocoaPods. See the [Android checklist](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/c6fde79ad3224a46a7ea342feb7316f9c3d486e8/doc/physical_device_verification.md#android-physical-device) and [iOS checklist](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/c6fde79ad3224a46a7ea342feb7316f9c3d486e8/doc/physical_device_verification.md#ios-physical-device) for hardware testing. The Android host overlay case remains unverified.

Physical API 37 follow-up tests on earlier implementation commits exercised Flutter engine reattachment and app-only live capture. [PR #39 retest](https://github.com/PSCHKLLR/secure_scramble_keypad/pull/39#issuecomment-8096574139) verified 35 native assertions, 10 sampled screenshots and fresh permission-omitted queries during active sharing. This does not establish exhaustive capture prevention or qualify every target device. Physical API 24–34 coverage remains deferred. The [physical iPhone 11 release-mode run](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/trunk/doc/verification/ios26_6_2026-12-29.md) on iOS 26.6 and candidate `7d3ca575` verified single-scene app-switcher blur, real recording query/stream and capture shield/clear/lock/recovery, and confirmed that ordinary screenshots remain visible. Mirroring, recorded-frame exposure, older iOS 15–16 capture and multi-window hardware remain unverified. Do not rely on native privacy controls for production security until the relevant behavior is verified on target devices.

## PIN handling

The controller overwrites its mutable digit buffer on clear, submission and disposal. It cannot erase the immutable string delivered to the completion callback, or copies made by the host. The app owns authentication, retries, authorization and safe handling of completed PINs.

Generic accessibility labels mask digit semantics by default, so screen readers cannot distinguish the digits by those labels. Disabling masking exposes default digit labels; custom controls must supply appropriate semantics. Evaluate accessibility and privacy trade-offs for your app.

See [installation](installation.md) for native setup and [example](examples.md) for host responsibilities.
