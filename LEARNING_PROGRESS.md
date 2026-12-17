# Learning progress

- **Last updated:** December 18, 2026 (Malaysia time)
- **Current implementation phase:** Phase 4 — Headless keypad UI
- **Current lesson:** Lesson 20 — Keypad grid and controller integration
- **Current sub-lesson:** 20.8.1 — Custom digit callbacks passed at `3bfb06e`. The default digit callback still bypasses the ownership check.

Initialized from local `main` at `2ed9382`, its working-tree diff, and the [implementation plan](IMPLEMENTATION_PLAN.md). Lesson 11 was the initial checkpoint. The observer implementation is present in the checkout, and Lesson 11 source review and the idle diagnostic check are recorded below. Physical-device verification was skipped.

## Completed lessons and milestones

| Lesson or milestone | Evidence |
| --- | --- |
| Phase 1 scaffold and Dart platform interface | The channel implementation and tests are present under `lib/src/platform/` and `test/`. The plan records eight passing package tests and no Material or Cupertino imports in `lib/`. The example analysis warning remains open. |
| Lesson 7 — Android Activity lifecycle wiring | Implemented in `22fc85d` and recorded in the plan. Physical-device coverage was skipped and remains unverified at the Phase 2 gate. |
| Android recording diagnostics | The example's start, query, and stop controls and event log are present in `example/lib/main.dart`. Commits `c2885b0` and `1e04e51` add and restore diagnostics coverage. The plan records a passing example widget test. |
| Lesson 12 — iOS engine-detach cleanup | On the iOS 26.5 Simulator, both `publishesPluginForEngineDetach()` and `removesBlurWhenEngineIsReleased()` passed at `8131325`. |
| Lesson 13 — iOS packaging | The CocoaPods example build at `c00bea6` and the SwiftPM-only host build against `4537fe2` both passed for Simulator. Both app bundles contained valid plugin privacy manifests matching the source. |
| Lesson 14.1 — iOS deployment target alignment | The locked CocoaPods install and Simulator build passed at `5830312`. The built app declares iOS 15.0 and the plan now lists the legacy fallback for iOS 15–16. |
| Lesson 15 — Secure digit shuffling | `fa9f1b2` added the secure shuffle. At `36b31df`, both shuffler tests and all 10 package tests passed. The distribution test checked all 100 digit-position pairs over 10,000 layouts. |
| Lesson 16.1 — PIN lifecycle clearing policy | `6ab4e6f` defines and exports all three policies. Library analysis found no issues and all 10 package tests passed. Widget lifecycle handling is pending. |
| Lesson 17 — Immutable keypad state | `f6b09b6` protects layout snapshots. At `0ffbb03`, library analysis was clean, all three state tests passed, and all 13 package tests passed. |
| Lesson 18 — Keypad controller and PIN buffer | 18.1 implemented at `fb85e9f`. Library analysis, both controller tests, and all 15 package tests passed. 18.2 reviewed at `58d30c4`. Library analysis, 7 controller tests and all 20 package tests passed. 18.3 implemented at `80edd63`. Library analysis, 12 controller tests and all 25 package tests passed. 18.3.1 reviewed at `c360b70`. Library analysis, 14 controller tests and all 27 package tests passed with debug assertions for backspace, clear and disposal. 18.4 completed at `c2aef40`. Library analysis, all 20 controller tests and all 33 package tests passed after the assignment fix. 18.5 completed at `93d43f6`. Library analysis, 25 controller tests and all 38 package tests passed. 18.6 completed at `3013dff`. Library analysis, 33 controller tests and all 46 package tests passed with simulated capture events. 18.7 completed at `9e05be3`. Library analysis, 45 controller tests and 58 package tests passed after the lifecycle condition fix. 18.8.1 reviewed at `fa3bbea`. Library analysis, 51 controller tests and 64 package tests passed. 18.8.2 passed at `de6f318`. Library analysis, 56 controller tests and 69 package tests passed, including the three callback delivery regressions. 18.8.3 passed at `edccb31`. Analysis of lib and test passed, as did 63 controller tests and all 76 package tests. Counts include a duplicate invalid-digit test. 18.8.4 cleanup implemented at `6465238`. Analysis of lib and test passed. All 68 controller tests and 81 package tests passed, including the duplicate invalid-digit case. Widget callback lifetime remains open for Phase 4. |
| Lesson 18.9 — Phase 3 verification | At `39ff647` the duplicate invalid-digit test was removed and both cleanup guards were exercised. Analysis of `lib/` and `test/` passed. All 69 controller tests and all 82 package tests passed. LCOV reported 100/100 lines and 51/51 branches for KeypadController, 9/9 and 2/2 for KeypadState, and 3/3 and 2/2 for SecureShuffler. |
| Lesson 19.1 — Default digit button | At `feadf13`, both semantics tests run without extra handles. Analysis of `lib/` and `test/`, all six widget tests and all 88 package tests passed. No Material or Cupertino imports were found in `lib/`. |
| Lesson 19.2 — Optional visual feedback | At `ed6f2e4`, analysis of `lib/` and `test/` passed. All 93 package tests passed, including 11 widget tests. Four temporary checks also passed for rapid taps, cancelled gestures, disabling the button and turning feedback off mid-highlight. |
| Lesson 20.1 — Keypad grid | At `6a2bdd2`, analysis of `lib/` and `test/`, 16 widget tests and all 98 package tests passed. A bare WidgetsApp verified digit order, bottom-center placement, reshuffling and hiding during simulated capture. |
| Lesson 20.2 — Digit submission | At `5984684`, the active callback guard was corrected. Analysis of `lib/` and `test/`, all 22 widget tests and all 104 package tests passed, including authentication exception recovery. |
| Lesson 20.3 — Entry ownership | At `b0e44a2`, the widget registers its handler before adding a digit. Callback and controller replacement and unmount clear partial entries. A stable rebuild retains the entry. Analysis of `lib/` and `test/`, 70 controller tests, 26 widget tests and all 109 package tests passed. |
| Lesson 20.4 — Backspace | At `085ca98`, analysis of `lib/` and `test/`, 71 controller tests, 31 widget tests and all 115 package tests passed. Backspace supports corrected submission, rejects empty and locked input and is hidden during simulated capture. Deferred cleanup after disposal restored controller coverage to 104/104 lines and 54/54 branches. |
| Lesson 20.5 — Optional reshuffling | At `2f78051`, analysis of `lib/` and `test/` passed. All 120 package tests passed, including 4 state, 73 controller and 33 widget tests. The default preserves layout identity. Opt-in reshuffling updates the grid after each accepted digit and submits `0482` in order. Locked input leaves the layout unchanged. |
| Lesson 20.6 — Lifecycle observation | At `34c7df0`, analysis of `lib/` and `test/`, all 38 widget tests and all 125 package tests passed. The five new tests cover the three lifecycle policies and observer removal. The widget declares `onBackground` as its default. |
| Lesson 20.7.1 — Protection tests (red) | On December 15, the working tree based on `34c7df0` passed analysis of `lib/` and `test/`. All 38 existing widget tests and the new lifecycle default check passed. Both protection tests failed at their first mount assertions with empty call lists, as expected. Rebuild and disposal assertions have yet to run. |
| Lesson 20.7.2 — Native protection requests | At `ba23a87`, analysis of `lib/` and `test/`, all 43 widget tests and all 130 package tests passed. Both red tests now pass. Opt-out, configuration changes and delayed enable after disposal are covered. Four temporary fake-platform checks also passed for overlapping enables in both completion orders and error reporting on enable and disable. |
| Lesson 20.7.3 — Initial capture query | At `8e0a91f`, the corrected rendering guard passed analysis of `lib/` and `test/`, all 47 widget tests and all 134 package tests. Active capture, delayed queries, disposal and controller replacement are covered. Three separate temporary checks passed for a current query error, a stale error after opt-out and a stale result after re-enabling. |
| Lesson 20.7.4 — Live capture subscription | At `b44c540`, analysis of `lib/` and `test/`, 52 widget tests and all 139 package tests passed. The fake platform covered capture transitions, cancellation, resubscription, a stale negative query and stream errors. Additional checks exposed the monitoring gaps below. |
| Lesson 20.7.5a — Monitoring failure handling | At `7806e34`, analysis of `lib/` and `test/`, all 54 widget tests and all 141 package tests passed. Closing the stream clears the PIN and hides the grid. A saved tap callback cannot add a digit after failure. The unsupported platform test verifies the fallback. A separate check confirmed that repeated errors followed by closure produce one report. |
| Lesson 20.7.5b — Conflicting capture results | At `c135de5`, analysis of `lib/` and `test/`, all 57 widget tests and all 144 package tests passed. The three new cases cover both confirmation results and capture restarting during confirmation. Five additional temporary checks passed for monitoring and query errors, opt-out, disposal and controller replacement while the confirmation was pending. |
| Lesson 20.7.5c — Privacy shield | At `eceaab2` on December 16, Flutter 3.47.9 analysis of `lib/` and `test/` passed in the actual checkout. All 58 widget tests and 145 package tests passed. The capture tests pump before checking restoration and cover both shield variants. LCOV recorded 145/167 package branches, including 56/69 for SecureScrambleKeypad and 54/54 for KeypadController. |

## Current and pending lessons

| Lesson or phase | Status |
| --- | --- |
| Lesson 8 — Android recording observer lifecycle | Callback ownership and stale callback guards are implemented in `60b381e` and recorded as source-reviewed. Runtime verification remains open. |
| Lesson 9 — Android recording stream subscription | Implemented in `fde5693` and corrected in `26e7eea`. The plan records source review of the one-shot query and initial state. Runtime verification remains open. |
| Lesson 11 — iOS scene capture observation | `7faa72b` and `12598aa` add the observer and stream lifecycle integration. `2ed9382` changes the example's CocoaPods integration. The Swift fixes for scene selection, registration, and cleanup are committed in `47393e6`. The plan records a passing debug simulator build and eight passing package tests on December 13. The working-tree Swift changes were source-reviewed and passed Swift 5 type-checking for an arm64 iOS 15.0 device target. Physical-device verification was skipped. |
| Lesson 20.8 — Custom digit keys | At `e4be852`, analysis of `lib/` and `test/`, 63 widget tests and all 150 package tests passed. Separate checks passed for lock, active capture, a callback created while disabled and disposal. Three failed when a saved tap crossed an ownership change. The read-only format check also flagged `test/widget_test.dart`. |
| Lesson 20.8.1 — Digit callback ownership | At `3bfb06e`, formatting of both changed Dart files, analysis of `lib/` and `test/`, 66 widget tests and 153 package tests passed. All seven separate custom key checks passed. Three temporary checks invoking a saved `DefaultKeyButton.onTap` each entered one digit after ownership changed. |
| Phase 4 — Headless keypad UI | Finish the default digit fix and regression tests before Lesson 20.9 (`backspaceBuilder`). The left action builder and haptics remain pending. |
| Phase 5 — Example app, CI/CD, and release | Pending. The current example provides recording diagnostics. The release examples, CI, documentation polish, and publishing checks remain open. |

The December 13 diagnostic clip shows the example running in an iPhone 17 Pro Max window labeled iOS 26.5. The log shows `Query: false`, an initial `Stream: false`, `Stopped listening`, and a fresh `Stream: false` after resubscribing. This verifies the idle app-level flow. Active recording transitions and native observer removal remain unverified.

## Outstanding verification and release blockers

On December 13, 2026, the maintainer chose to skip all physical-device testing on Android and iOS. The implementation plan's physical-device release gate remains unmet.

- **Phase 1 analysis gate.** At `39ff647`, `flutter analyze --no-pub` reported one unused import in `example/integration_test/plugin_integration_test.dart:12`. The placeholder test has no active assertions.
- **Android physical-device checks — skipped.** Screenshot blocking, host `FLAG_SECURE` preservation, Activity detach and reattach, and Android 15+ recording queries, stream events, and cancellation remain unverified on physical hardware. The plan records a passing debug Kotlin compilation.
- **iOS physical-device checks — skipped.** App-switcher blur, capture queries and stream events, cancellation, and resubscription remain unverified on physical hardware, including the legacy notification and scene trait paths.
- **iOS CocoaPods Profile configuration.** The debug Simulator build passed, but CocoaPods still warns that the Runner Profile configuration does not include its generated Profile settings.
- **Later release gates.** Complete widget and platform integration verification, example flows, CI, supported Flutter version checks, and zero-warning publishing dry run specified in the plan. The December 18, 2026 target remains subject to these gates.

## Next recommended lesson

Finish Lesson 20.8.1 by passing the existing version-checked `onTap` to `DefaultKeyButton` in `_buildDigit`. Run the three ownership cases for both default and custom keys, checking that saved callbacks are ignored and fresh taps work. Rerun formatting, analysis, widget tests and package branch coverage.

Use `/Users/ridwan/flutter/bin/flutter` with the current package configuration. The Homebrew 3.50.0 runner mixed SDKs and failed during compilation, so 3.50 compatibility remains unverified.

Physical-device verification remains an unmet Phase 2 release gate. The older weak-reference cleanup block remains in `detachFromEngine(for:)`.
