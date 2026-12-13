# Learning progress

- **Last updated:** December 13, 2026 (Malaysia time)
- **Current implementation phase:** Phase 2 — Native Security Implementations
- **Current lesson:** Lesson 11 — iOS scene capture observation
- **Current sub-lesson:** Review the working-tree observer fixes and verify capture and subscription behavior on a physical iOS device.

Initialized from local `main` at `2ed9382`, its working-tree diff, and the [implementation plan](IMPLEMENTATION_PLAN.md). Lesson 11 is the maintainer's last known checkpoint. The observer implementation is present in the checkout, and Lesson 11 remains open for review and device verification.

## Completed lessons and milestones

| Lesson or milestone | Evidence |
| --- | --- |
| Phase 1 scaffold and Dart platform interface | The channel implementation and tests are present under `lib/src/platform/` and `test/`. The plan records eight passing package tests and no Material or Cupertino imports in `lib/`. A clean analysis run still needs confirmation. |
| Lesson 7 — Android Activity lifecycle wiring | Implemented in `22fc85d` and recorded in the plan. Physical-device coverage remains part of the Phase 2 gate. |
| Android recording diagnostics | The example's start, query, and stop controls and event log are present in `example/lib/main.dart`. Commits `c2885b0` and `1e04e51` add and restore diagnostics coverage. The plan records a passing example widget test. |

## Current and pending lessons

| Lesson or phase | Status |
| --- | --- |
| Lesson 8 — Android recording observer lifecycle | Callback ownership and stale callback guards are implemented in `60b381e` and recorded as source-reviewed. Runtime verification remains open. |
| Lesson 9 — Android recording stream subscription | Implemented in `fde5693` and corrected in `26e7eea`. The plan records source review of the one-shot query and initial state. Runtime verification remains open. |
| Lesson 11 — iOS scene capture observation | `7faa72b` and `12598aa` add the observer and stream lifecycle integration. `2ed9382` changes the example's CocoaPods integration. The Swift fixes for scene selection, registration, and cleanup are still uncommitted. The plan records a passing debug simulator build and eight passing package tests on December 13. Physical-device verification remains open. |
| Phase 3 — Core Dart controller and security logic | Pending. The planned secure shuffle, keypad state, PIN buffer, controller, and their tests are absent. |
| Phase 4 — Headless keypad UI | Pending. The planned keypad widgets, lifecycle wiring, capture shield, and widget tests are absent. |
| Phase 5 — Example app, CI/CD, and release | Pending. The current example provides recording diagnostics. The release examples, CI, documentation polish, and publishing checks remain open. |

## Outstanding verification and release blockers

- **Phase 1 analysis gate.** Rerun `flutter analyze` to confirm the current checkout is clean. The earlier plan summary mentions unused example imports, and the current diagnostics source references symbols from those imports.
- **Android Phase 2 device gate.** On a physical device, verify screenshot blocking, preservation of the host's pre-existing `FLAG_SECURE`, and Activity detach and reattach behavior. On Android 15+, verify the one-shot recording query, initial stream event, start and stop events, and cancellation. The plan records a passing debug Kotlin compilation and defers the Android 15+ runtime check until suitable hardware or an emulator is available. The phase exit gate requires physical-device evidence.
- **iOS Phase 2 device gate.** Verify app-switcher blur, capture queries and stream events, cancellation, and resubscription on physical hardware. Cover the legacy notification path on a supported older iOS version and the scene trait path on a supported newer version.
- **iOS packaging and deployment target.** Verify clean builds under both SwiftPM and CocoaPods. The plugin manifests and example Xcode project target iOS 15.0. The plan describes a fallback for iOS 13–16, so resolve the scope of iOS 13–14 support before signing off on deployment-target alignment.
- **Later release gates.** Complete the controller and widget verification, example flows, CI, supported Flutter version checks, and zero-warning publishing dry run specified in the plan. The December 18, 2026 target remains subject to these gates.

## Next recommended lesson

Continue Lesson 11 using the recording diagnostics in `example/lib/main.dart`. Review the uncommitted changes in `ios/secure_scramble_keypad/Sources/secure_scramble_keypad/SecureScrambleKeypadPlugin.swift`, then verify the one-shot query and initial stream value on a physical iOS device. Start and stop capture, cancel the subscription, and subscribe again. Record the device, OS version, expected and observed events, and any failures. Keep app-switcher blur and any remaining platform checks open until verified.
