# Learning progress

- **Last updated:** December 13, 2026 (Malaysia time)
- **Current implementation phase:** Phase 2 — Native Security Implementations
- **Current lesson:** Lesson 13 — iOS packaging
- **Current sub-lesson:** 13.2 — Add the privacy manifest to the SwiftPM target resources. Verified in a temporary copy. Repository edit pending.

Initialized from local `main` at `2ed9382`, its working-tree diff, and the [implementation plan](IMPLEMENTATION_PLAN.md). Lesson 11 was the initial checkpoint. The observer implementation is present in the checkout, and Lesson 11 source review and the idle diagnostic check are recorded below. Physical-device verification was skipped.

## Completed lessons and milestones

| Lesson or milestone | Evidence |
| --- | --- |
| Phase 1 scaffold and Dart platform interface | The channel implementation and tests are present under `lib/src/platform/` and `test/`. The plan records eight passing package tests and no Material or Cupertino imports in `lib/`. A clean analysis run still needs confirmation. |
| Lesson 7 — Android Activity lifecycle wiring | Implemented in `22fc85d` and recorded in the plan. Physical-device coverage was skipped and remains unverified at the Phase 2 gate. |
| Android recording diagnostics | The example's start, query, and stop controls and event log are present in `example/lib/main.dart`. Commits `c2885b0` and `1e04e51` add and restore diagnostics coverage. The plan records a passing example widget test. |

| Lesson 12 — iOS engine-detach cleanup | On the iOS 26.5 Simulator, both `publishesPluginForEngineDetach()` and `removesBlurWhenEngineIsReleased()` passed at `8131325`. |

## Current and pending lessons

| Lesson or phase | Status |
| --- | --- |
| Lesson 8 — Android recording observer lifecycle | Callback ownership and stale callback guards are implemented in `60b381e` and recorded as source-reviewed. Runtime verification remains open. |
| Lesson 9 — Android recording stream subscription | Implemented in `fde5693` and corrected in `26e7eea`. The plan records source review of the one-shot query and initial state. Runtime verification remains open. |
| Lesson 11 — iOS scene capture observation | `7faa72b` and `12598aa` add the observer and stream lifecycle integration. `2ed9382` changes the example's CocoaPods integration. The Swift fixes for scene selection, registration, and cleanup are committed in `47393e6`. The plan records a passing debug simulator build and eight passing package tests on December 13. The working-tree Swift changes were source-reviewed and passed Swift 5 type-checking for an arm64 iOS 15.0 device target. Physical-device verification was skipped. |
| Lesson 13 — iOS packaging | 13.1 verified at `c00bea6`. The CocoaPods debug Simulator build passed, and the plugin framework contains a valid manifest matching the source file. A separate SwiftPM-only Simulator host built with the checked-out plugin but lacked the plugin manifest. Enabling the resource declaration in a temporary copy produced a valid, matching manifest in the host app. |
| Phase 3 — Core Dart controller and security logic | Pending. The planned secure shuffle, keypad state, PIN buffer, controller, and their tests are absent. |
| Phase 4 — Headless keypad UI | Pending. The planned keypad widgets, lifecycle wiring, capture shield, and widget tests are absent. |
| Phase 5 — Example app, CI/CD, and release | Pending. The current example provides recording diagnostics. The release examples, CI, documentation polish, and publishing checks remain open. |

The December 13 diagnostic clip shows the example running in an iPhone 17 Pro Max window labeled iOS 26.5. The log shows `Query: false`, an initial `Stream: false`, `Stopped listening`, and a fresh `Stream: false` after resubscribing. This verifies the idle app-level flow. Active recording transitions and native observer removal remain unverified.

## Outstanding verification and release blockers

On December 13, 2026, the maintainer chose to skip all physical-device testing on Android and iOS. The implementation plan's physical-device release gate remains unmet.

- **Phase 1 analysis gate.** Rerun `flutter analyze` to confirm the current checkout is clean. The earlier plan summary mentions unused example imports, and the current diagnostics source references symbols from those imports.
- **Android physical-device checks — skipped.** Screenshot blocking, host `FLAG_SECURE` preservation, Activity detach and reattach, and Android 15+ recording queries, stream events, and cancellation remain unverified on physical hardware. The plan records a passing debug Kotlin compilation.
- **iOS physical-device checks — skipped.** App-switcher blur, capture queries and stream events, cancellation, and resubscription remain unverified on physical hardware, including the legacy notification and scene trait paths.
- **iOS packaging and deployment target.** Verify clean builds under both SwiftPM and CocoaPods. The plugin manifests and example Xcode project target iOS 15.0. The plan describes a fallback for iOS 13–16, so resolve the scope of iOS 13–14 support before signing off on deployment-target alignment.
- **Later release gates.** Complete the controller and widget verification, example flows, CI, supported Flutter version checks, and zero-warning publishing dry run specified in the plan. The December 18, 2026 target remains subject to these gates.

## Next recommended lesson

Complete Lesson 13.2 by enabling `.process("PrivacyInfo.xcprivacy")` in the SwiftPM target and checking the built app. The older weak-reference cleanup block also remains in `detachFromEngine(for:)` at `c00bea6`.
