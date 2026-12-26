# `secure_scramble_keypad` — Technical Specification & Implementation Plan (v1.0 Final)

## Current progress

- Implementation (#11) follows the iOS Flutter host window for blur, capture readings and lifecycle changes. Each simultaneous Flutter view requires its own engine.
- Verification for #11 passed seven native tests on an iPhone 17 Pro simulator running iOS 26.5, including simulated scene changes and two Flutter engines. Physical multi-window verification remains open under I08.

- Implementation (#9) separates loading, protection failure and confirmed capture. The built-in recovery action and optional `protectionErrorBuilder` retry monitoring and require a fresh capture query.
- Verification for #9 covers simulated setup, query and stream failures, keyboard and semantics activation, repeated retries, stale callbacks and native reference balancing. Physical screen reader behavior remains unverified.

- Implementation (#10) checks native mobile status before showing the keypad. An inactive request needs a fresh enable. Pending and unavailable checks can retry the existing request.
- Verification for #10 covers simulated missing registration, invalid status, recovery and optional recording support. Native device transitions still need hardware checks.

- Android integration guidance separates the host window's overlay policy from the plugin's capture controls. The plugin requests no additional permission.
- Verification of host overlay behavior and assistive tool compatibility remains open under A12.

- The local iPhone Simulator script and Flutter 3.50.0 CocoaPods CI job run the same native lifecycle and Flutter integration suites. The example now exercises idle capture queries and resubscription, PIN retry, and transaction cancellation and approval through the native plugin.
- Local verification on December 25, 2026 with Flutter 3.50.0 and Xcode 26.6 passed four Swift tests and three Flutter integration tests on an iPhone 17 Pro simulator running iOS 26.5. Formatting, analysis and all 23 example widget tests passed. Physical iPhone checks I01–I07 remain open.

- CI implementation (#15) runs `plugin_integration_test.dart` on an Android API 35 emulator and the iOS Simulator with Flutter 3.50.0. It exercises the native protection cycle, capture query and initial stream event.
- Verification scope for #15 covers channel registration and responses. Live capture and app-switcher privacy still need the physical checks in #12 and #13.

- Patch implementation (#7, #8) cancels stale digit and backspace gestures and defers monitoring opt-out during reported capture.
- Local verification on Flutter 3.50.0 passed analysis, 204 package tests and 23 example tests. Capture transitions used a fake platform. The hardware checks below remain open.

Keypad progress reviewed 19 December 2026 against `main` at `10a9e5f`. Source review was cross-checked with the latest hosted CI job logs and recorded local build/verification evidence. Implementation checkmarks indicate that the planned code is present; they do not certify physical-device behavior. The original hardware acceptance criteria remain unmet and are retained as verification follow-up; the maintainer elected to release the stable API version with these limitations disclosed (Lesson 29.5).

| Phase | Implementation | Verification / exit gate |
|---|---|---|
| 1. Scaffold and platform interface | Complete | Passed at `cd07fa6`; analysis, channel tests and headless imports verified. |
| 2. Native security | Planned Android and iOS implementation present; teardown lifecycle alignment source-reviewed | Partial. Android debug Kotlin compilation and manifest merging, iOS Simulator query and blur teardown tests, SwiftPM and CocoaPods debug builds/manifest packaging passed previously. Maintainer-reported normal example testing passed on Galaxy A16 5G (Android 16/API 36); A08/A11 and the API 36 permission-omitted branch passed the disposable native fixture; real Activity recreation with manually dispatched plugin lifecycle passed. Full embedding dispatch, older Android/live-capture case evidence and all iOS physical checks remain open. The phase exit gate is **unmet**. |
| 3. Dart controller and security logic | Complete | Passed. Latest recorded controller coverage is 111/111 lines and 56/56 branches at `b291251`; package tests pass at `067f8e0`. |
| 4. Headless keypad UI | Complete | Passed at `b291251`, including privacy callback regression checks and bare WidgetsApp suite; package tests pass at `067f8e0`. Physical haptics remain unverified. |
| 5. Example, CI, and release | In progress; Lessons 21–27 and 28.1 complete; 28.2–28.3 complete; 29.1 release-readiness review complete; 29.2 beta candidate verified; 29.3 Android example device check; 29.4 Android physical fixture/stable preparation | At `e871e24`, Flutter 3.27.0/Dart 3.6.0 passed all 186 package tests and the consumer smoke test. The independent Flutter 3.47.9/3.50.0 CI matrix also passed, including zero-warning publish dry runs. Changelog, exclusions, MIT license and development metadata verified. At `d7772f9`, all five native consumer builds passed: Android and iOS CocoaPods on Flutter 3.27.0/3.50.0, plus SwiftPM on 3.50.0. Flutter 3.27.0 Android requires an API 36-compatible host toolchain (verified AGP 8.10.1/Gradle 8.11.1/KGP 2.2.21/JDK 17); the original default template did not pass. Package quality scoring passed at `71131ec` (160/160, 100% public API Dartdoc coverage). All four native example builds and targeted warning guards passed at `155d5b4`; all four lifecycle tests and 12 hosted jobs passed at `f4e9fe5`. Final beta candidate at `f9a3835` passed 13/13 hosted jobs; the beta upload was confirmed via pub.dev. The maintainer approved stable API publication; physical security acceptance remains open. |

### Latest verification — 19 December 2026

[Flutter CI](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50428863978) for `d7772f9` completed successfully. Both SDK jobs reported:

| Check | Flutter 3.47.9 | Flutter 3.50.0 |
|---|---|---|
| Format (23 Dart files) | Passed, 0 changed | Passed, 0 changed |
| Analysis | No issues found | No issues found |
| Package tests | 186 passed | 186 passed |
| Example widget tests | 23 passed | 23 passed |
| LCOV upload | Passed | Passed |
| Publish dry run | 0 warnings | 0 warnings |

Latest recorded local coverage (Lesson 25): 379/396 lines (95.7%) and 159/186 branches (85.5%) for the package. This review verified hosted CI logs rather than rerunning locally. The independent [native SDK matrix](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50428864000) at `d7772f9` passed all five fresh consumer builds, including both debug APKs, three unsigned iOS Simulator apps, plugin registration and matching iOS privacy manifests. It does not verify physical-device behavior.

### Release work and outstanding verification

- **Lesson 26 — release packaging (complete):** Changelog verification passed at `7f52616` (26.1). `.pubignore` excludes internal project files and duplicate hosted demo GIFs at `4b4521a` (26.2), MIT license added at `e8bb1a8` (26.3), and native development metadata aligned at `fa0878a` (26.4). Hosted CI run 9 verified the archive dropped from about 1 MB to 78 KB, retaining the library, Android/iOS files including the privacy manifest, tests, example and license. Run 10 passed both SDKs and zero-warning publish dry runs with the aligned metadata. Final public release version remains undecided.
- **Lesson 27 — compatibility (complete):** (27.1) Run a separate Flutter 3.27.0/Dart 3.6.0 minimum SDK consumer smoke test that resolves the plugin as a dependency, renders the headless keypad and completes a reshuffled PIN entry. This avoids the newer root lint dependency and Material UI example dependencies. [Minimum SDK CI run 1](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50425810763) passed at `8f1180a`. Logs confirmed Flutter 3.27.0/Dart 3.6.0, dependency resolution and one successful public-API widget test (all ten digits, leading-zero PIN submission across per-tap reshuffles, cleared entry and unlocked state). This is a consumer smoke test, not the full package suite or native integration. (27.2) Source review found all six existing Dart test files use the Flutter SDK test framework and package imports. The minimum-SDK workflow now copies them into the temporary consumer and runs them alongside the public-API smoke test; test changes also trigger this workflow. YAML/shell checks passed. [Minimum SDK CI run 2](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50426337259) at `e871e24` verified Flutter 3.27.0/Dart 3.6.0 and all 187 tests (186 existing package tests plus one consumer test). No incompatible Dart APIs were found, and no source code or existing development dependencies changed. This verifies the copied package suite, not the modern example app, root development toolchain, or native builds at the floor. (27.3) Introduce `.github/workflows/native_flutter_sdk.yml`, an independent compile-and-package probe using fresh downstream hosts on Flutter 3.27.0 and 3.50.0. Android builds set `minSdk` to 24 and `compileSdk` to at least 36. The modern host retains its generated Gradle/Kotlin versions; the 3.27.0 Android host now uses explicit API 36-compatible versions (AGP 8.10.1, Gradle 8.11.1, KGP 2.2.21, JDK 17). CocoaPods hosts build at iOS 15.0 on both SDKs; a separate 3.50.0 job exercises SwiftPM. The jobs check plugin registration and the iOS privacy manifest. YAML, Bash and embedded Python syntax and both Android SDK template substitutions passed locally. The initial workflow definition was rejected before jobs ran; the consumer temporary path was moved into a runner step. [Native SDK CI run 2](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50427332851) at `e9303cf` passed all three iOS jobs (Xcode 26.6), including plugin registration, selected integration and matching bundled privacy manifest. Both Android jobs failed before compilation because Ubuntu 26.04 could not find `sdkmanager`. Pinned Android jobs to Ubuntu 24.04 and added explicit SDK discovery. [Native SDK CI run 3](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50427750593) at `0de2d6e` confirmed Android 3.50.0 built a debug APK and registered the plugin, but Android 3.27.0 (host AGP 8.1.0, Kotlin 1.8.22, Gradle 8.3) failed during Kotlin DSL compilation because the plugin assumed built-in Kotlin and the newer project-level `compilerOptions` DSL. The two CocoaPods builds also passed again. The plugin's Gradle script now applies KGP only on AGP <9 and configures JVM 17 at task level (available in KGP 1.8 and 2.x; verified the cached 1.8.22/2.4.20 API classes with `javap`). This follows Flutter's [pre-3.44 migration approach](https://docs.flutter.dev/release/breaking-changes/migrate-to-built-in-kotlin/for-plugin-authors), using task-level compiler options to preserve compatibility with the older KGP. No SDK floor or native implementation logic changed. [Native SDK CI run 4](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50428347380) at `4e91e34` passed all three iOS builds and Android 3.50.0; the Android 3.27.0 retry reached source-set configuration but failed with `DefaultAndroidSourceSet_Decorated`/`AndroidLibrarySourceSet` classloader mismatch. The plugin no longer declares a separate AGP/KGP buildscript classpath, instead using the host's build tools. Standalone Android plugin defaults are retained in `android/settings.gradle.kts` (ignored when the host includes the plugin as a subproject). The stock Flutter 3.27.0 Android template's AGP 8.1.0 is outside Android's supported compileSdk 36 tooling (minimum AGP 8.9.1; [Android compatibility table](https://developer.android.com/build/releases/about-agp)). The gating floor test therefore keeps Flutter 3.27.0/Dart 3.6.0 and upgrades only the generated host build tools to AGP 8.10.1/Gradle 8.11.1/KGP 2.2.21. The historic unsupported-template failures remain recorded, rather than claiming default-template support. YAML, Bash, Python syntax and exact toolchain substitution checks passed. [Native SDK CI run 5](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50428864000) at `d7772f9` passed all five jobs: both Android debug APK builds (the floor logs show AGP 8.10.1, Gradle 8.11.1, KGP 2.2.21 and JDK 17), CocoaPods on both Flutter versions and SwiftPM on 3.50.0 (Xcode 26.6). Registration and the iOS privacy manifests passed. Lesson 27.3 complete. (27.4) The README documents the verified Flutter/Dart and native host configurations, the API 36 Android build-tool requirement, and limitations. This verifies compilation/packaging, not physical-device behavior, the newer root development dependencies or the modern example app at the Flutter floor. Root/example native build warnings and physical-device acceptance are still open. Lesson 27.4 complete.
- **Native follow-up:** Targeted native example warning cleanup is verified at `155d5b4`; remaining toolchain diagnostics are documented. iOS observer lifetime and detach cleanup are verified by the four hosted Simulator regressions (Lesson 28.3 complete). Physical-device acceptance remains open.
- **Physical-device gate:** Android screenshot blocking, existing host flag preservation, Activity rotation/reattachment and recording transitions; iOS app-switcher blur, capture/mirroring transitions, legacy and current capture paths, cancellation and resubscription. These were skipped by the maintainer and remain unverified; simulator and fake-platform tests are not equivalent.
- **Lesson 28.1 — Package quality scoring (complete):** Added `.github/workflows/package_quality.yml` using Flutter 3.50.0 and pinned `pana` 0.23.20. It analyzes a clean `git archive` copy of the candidate, requires full available points (exit-code threshold 0), and saves the report artifact even on a score deficit. The workflow runs on changes to published package files or by manual dispatch. Local YAML and shell syntax checks passed. [First scoring run](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50429613452) activated `pana` 0.23.19 but stopped before analysis because its CLI rejects `--help`. Removed the unnecessary command and updated the pin to 0.23.20, the newer available version reported by pub. [Package quality CI run 2](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50429807596) at `71131ec` passed using `pana` 0.23.20: **160/160** points (30/30 file conventions, 20/20 documentation, 20/20 platform support, 50/50 static analysis, 40/40 dependencies), with 54/54 public API elements documented, SwiftPM-ready and built-in Kotlin-ready checks passed. Both regular Flutter jobs also passed in [Flutter CI](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50429807582). The score is a pre-publication estimate, not the live pub.dev score or proof of native runtime security.
- **Lesson 28.2 — Native example warning review:** Added independent `.github/workflows/native_example.yml` to build the actual bundled example app (not the isolated native consumer) with Flutter 3.47.9 and 3.50.0 on Android and iOS CocoaPods. Capture verbose build logs and Gradle warning-mode diagnostics, verify the debug APK/unsigned Simulator app and plugin registration, retain logs, and inspect the iOS Profile build settings without compiling or running on a device. Source review confirms the existing manifest package attribute, redundant safe call after a null guard, and Runner Profile pointing to `Release.xcconfig`. Reproduce and categorize warnings before changing configuration. Baseline [native example CI](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50446993278) at `9f4816d` passed all four builds and Profile settings inspection. Both Android jobs reproduced `UNNECESSARY_SAFE_CALL` and compatibility warnings; both iOS jobs reproduced the CocoaPods Profile base-configuration warning. The older ignored namespace attribute was present in source but not confirmed by the retained baseline summary. Removed the redundant manifest package attribute (namespace and recording permission unchanged), removed the safe call after the null guard, and assigned a dedicated Runner `Flutter/Profile.xcconfig` including the generated Profile Pods settings and Flutter `Generated.xcconfig`. CI now checks APK recording permission, guards against recurrence of these source/configuration warnings, and checks Profile settings. Local Xcode project parsing, Android manifest validation, YAML and shell syntax checks passed. Targeted hosted verification is partial. [Fix verification run](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50447690786) at `51fbfc7` passed both iOS example builds and Profile settings guards; both Android APKs built successfully and `aapt` verified the recording permission, but the overly broad namespace-log guard detected a remaining diagnostic. No Kotlin unnecessary-safe-call warning was surfaced on either SDK. The repository manifest and example main/debug/profile manifests no longer declare `package`. Both tested Flutter SDKs' `integration_test` Android manifest still declares it. Scope the guard to XML parsing of repository-owned plugin/example manifests, retain all dependency diagnostics with context, and keep the Kotlin safe-call warning guard. The revised check still needs hosted confirmation. [Flutter CI](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50447690787) at `51fbfc7` passed both jobs (186 package tests, 23 example tests, zero-warning publish dry runs); [package quality](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50447690738) again passed 160/160. All five [native consumer builds](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50447690756) passed at the same commit. No source changes are needed for the narrowed diagnostic guard. Gradle's legacy Kotlin/new DSL opt-out and variant, source-set/task API deprecations affect the current Flutter/AGP compatibility path, including the plugin's cross-version build script; retain the tested host configuration for now rather than adopt an AGP 9-only DSL. iOS additionally reports Xcode/Flutter toolchain diagnostics (Swift debug environment variables, missing Metal toolchain search path, and AppIntents metadata). These are documented, not suppressed. A warning-free build and actual signed Profile/device behavior are not established. Final [native example CI](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50448179056) at `155d5b4` passed all four jobs. Both Android logs explicitly associate the remaining namespace message with the Flutter SDK `integration_test` manifest; the four repository manifest checks, APK recording permission and Kotlin warning guard passed. Both iOS Profile checks and CocoaPods warning guards passed. [Regular CI](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50448179016) passed both SDK jobs. Lesson 28.2 complete for targeted cleanup; the native builds are not warning-free.
- **Lesson 28.3 — iOS observer lifetime and engine teardown:** Reviewed the iOS plugin's distinct observer lifetimes. Application lifecycle and legacy capture notifications stay registered for the plugin lifetime (callbacks guard protection count or event sink); scene capture trait registration is attached to the stream and removed on cancel, scene replacement, detach or deinit. The blur is removed on activation, protection count reaching zero or engine detach. The plan now explicitly preserves capture queries and streaming when protection is disabled. Removed only the redundant weak-self queued blur removal in `detachFromEngine(for:)`; retain the overlay itself until it is removed on the main queue even if the engine releases the plugin. Added serialized Swift Testing regressions in `example/ios/RunnerTests/RunnerTests.swift`: existing publication and engine release tests, new reference-count/reenable/foreground removal test and idle capture query/zero-count/deduplication/cancel/resubscribe test. The native example matrix now runs the RunnerTests suite using an available iPhone Simulator on Flutter 3.50.0 CocoaPods. Local Swift 5 type-check of the modified plugin and tests for arm64 iOS Simulator and workflow YAML/Bash syntax checks passed. Local Simulator service was inaccessible, so execution was performed in hosted CI. Actual device capture behavior and observer removal during real recording are not verified. At `f4e9fe5`, [Flutter CI](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50454021148) passed both SDK jobs (186 package tests, 23 example tests, clean analysis and zero-warning publish dry runs), [package quality](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50454021174) remained 160/160, and all five [native consumer builds](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50454021164) passed. All four [native example jobs](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50454021112) at `f4e9fe5` completed successfully. The Flutter 3.50.0 CocoaPods RunnerTests log confirms all four native Simulator tests passed: plugin publication, blur removal on engine release, reference-counted blur removal/reenable, and capture query/stream idle cancellation/resubscribe. All 12 hosted jobs passed. This verifies the tested Simulator lifecycle behavior, not live recording transitions or physical-device security. Lesson 28.3 complete.
- **Lesson 29.1 — Release-readiness review:** Release-readiness review: the package implementation and automated tests/builds are complete for their tested configurations. The 160/160 `pana` score, 187-test minimum-SDK consumer suite, five native consumer builds, four example builds and four native Simulator lifecycle tests do not establish runtime screenshot blocking, live recording/mirroring detection, app-switcher confidentiality on hardware, host `FLAG_SECURE` preservation on hardware, or physical Activity detach/reattach. These and warning-free native builds remain open. Keep the stable `1.0.0` release gate unmet. Recommend preparing `0.1.0-beta.1` as an explicitly experimental preview candidate, only with maintainer approval; no publication, release tag or version metadata change until the maintainer chooses. For any preview, prominently disclose unverified device behavior and advise against production reliance. Repeat the release-candidate automated matrix and zero-warning publish dry run after version alignment.
- **Lesson 29.2 — Beta candidate preparation:** The maintainer approved preparing and publishing `0.1.0-beta.1` as an experimental prerelease on December 19, 2026. Aligned the Dart package, Android library, CocoaPods spec, example path-dependency lockfiles and changelog; the private example app's separate version and SwiftPM descriptor remain unchanged. The README explicitly labels the prerelease and warns against production reliance on unverified native privacy controls. Added [physical-device verification checklist](doc/physical_device_verification.md) with Android and iOS device/OS scenarios, temporary host fixtures, evidence and explicit blocked cases. No physical-device test was executed. Local YAML version, path lockfile, podspec syntax and regenerated CocoaPods checksum checks passed. The beta candidate is not yet published; verify clean hosted CI, native/ minimum-SDK matrices, `pana` and zero-warning dry runs before the first upload through the maintainer's pub.dev account. Stable `1.0.0` acceptance remains unmet. At `f9a3835`, [regular CI](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50455358678) passed 186 package and 23 example tests and both zero-warning `0.1.0-beta.1` dry runs; [minimum SDK CI](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50455358640) passed 187 tests with the beta path package; [quality](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50455358636) passed 160/160; [native consumer builds](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50455358665) passed all five. All four [native example jobs](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50455358608) at `f9a3835` completed successfully; the Flutter 3.50.0 CocoaPods log shows all four Simulator lifecycle tests passed and `TEST SUCCEEDED`. All 13 hosted candidate jobs passed. First public upload remains pending confirmation. The documentation-updated beta at `e18edc9` also passed both [Flutter CI](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50457474092) jobs (186 package/23 example tests each, zero-warning dry runs), and [package quality](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50457474059) remained 160/160.
- **Lesson 29.3 — Android physical-device example check:** On December 19, 2026 the maintainer reported that normal Android physical-device example testing worked as expected on a Samsung Galaxy A16 5G (SM-A166P), Android 16 / API 36. Read-only ADB device properties corroborated the model and OS/API, and the local checkout was `7681071` (same package sources as `f9a3835`). The maintainer confirmed only normal example tests were performed; per-case logs, exact tested build mode, recording-positive shield transition, and native fixture cases were not independently verified. Record A01–A07 as a maintainer-reported normal-example group result, not a certification of each condition. A08 host `FLAG_SECURE` preservation, A09 actual Activity config-change detach/reattach, A10 older Android and permission-removed paths, A11 reference counting, and all iOS physical cases remain open. The stable physical-device acceptance gate is unmet.
- **Lesson 29.4 — Physical Android fixtures and stable preparation:** On December 19, 2026, with the maintainer's approval, ran two disposable native fixture APKs on the physical Galaxy A16 5G (SM-A166P, Android 16/API 36). Used the release-compiled plugin classes from the maintainer's local `7681071` checkout and matching Flutter embedding/Kotlin runtime; no production source or normal installed example was modified. Both APKs were uninstalled afterward. All 22 native assertions and 10 sampled ADB screen-capture checks passed. A08 host-owned `FLAG_SECURE` stayed set after releases; A11 double-enable/first-disable retained protection and final disable cleared it when not host-owned. A09 real Android `Activity.recreate()` confirmed old/new Activity identity, `isChangingConfigurations=true`, manually dispatched ActivityAware detach/reattach, rebound Activity and new recording callback, idle state, cancellation and protection release. Full Flutter engine-driven callback dispatch and live recording during recreation remain unverified. A10 permission-omitted manifest confirmed permission absent, false query/initial stream, no registered callback, protected black sample and restored visible sample after release; API 24–34 and live recording conditions still need testing. Captures sampled the central test-only solid-color region (all visible samples green, all protected samples black); they are not exhaustive video/pixel leakage evidence. Added reproducible test-only harness under `tool/android_physical_fixture/` (excluded from published package) and [sanitized physical evidence](doc/verification/android_api36_2026-12-19.md). The portable wrapper was syntax-checked; the same fixture logic/build/ADB sequence was executed locally. iOS physical hardware is still unavailable. Keep `0.1.0-beta.1` version metadata until stable acceptance is met; do not publish or tag `1.0.0` yet. [Stable release checklist](doc/stable_release_checklist.md) defines outstanding Android cases, both iOS capture API paths/hardware tests, explicit support-scope decisions if a device is unavailable, warning remediation/acceptance, version alignment, full candidate CI and dry run, and maintainer approval for publication. The preview publication remains separately pending confirmation.
- **Release verification:** Repeat final clean-candidate CI and publish dry run for `0.1.0-beta.1`; first publish only after verification. Complete the outstanding physical-device and warning-free native build checks before stable release. The original 18 December target has passed.

- **Lesson 29.5 — First stable API release:** The maintainer explicitly requested publishing `1.0.0` on December 19, 2026 despite outstanding physical-device checks. The pub.dev package API confirmed `0.1.0-beta.1` is live. Aligned all version metadata and updated the public installation instructions and changelog. No core implementation or API changed. Stable versioning is an API milestone, not a native security certification; the original unmet hardware criteria remain open for follow-up. All 13 hosted candidate jobs passed at `9b1fe01`: [Flutter CI](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50458857344), [minimum SDK](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50458857338), [package quality](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50458857327) (160/160), [native consumer builds](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50458857365) and [native example builds/lifecycle tests](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50458857399). Local dry run passed (87 KB compressed, zero warnings). The authenticated upload was attempted but Dart could not refresh credentials in the restricted workspace; pub.dev still returned only `0.1.0-beta.1`. Maintainer's authenticated terminal upload and public version confirmation remain pending.

**Current lesson:** Lesson 29.5 — first stable API version prepared; all candidate CI and dry runs pass; authenticated publication is pending. Continue physical-device acceptance and native warning follow-up separately.

**Lesson 26.1 — December 19, 2026:** `CHANGELOG.md` now documents the initial feature set, platform behavior and known limitations. The local isolated dry run was attempted but the SDK cache was not writable and offline dependency resolution for the example was incomplete. Verification was deferred to hosted CI. Hosted [CI run 5](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50422760755) passed formatting, analysis, package tests and example tests on both SDKs but the publish validator rejected the `Unreleased` heading because it omitted `0.0.1`. The heading now matches the current development version and explicitly identifies it as unreleased. The package version is unchanged, and the actual public release version still needs a decision. The corrected changelog passed [Flutter CI run 6](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50423033827) at `7f52616`: both SDKs formatted 23 files with no changes, reported clean analysis, passed 186 package and 23 example tests, uploaded LCOV, and included `CHANGELOG.md` in a zero-warning publish dry run. Lesson 26.1 is complete. No package was published.

Android Lesson 8 callback ownership is committed in `60b381e` and checked by source review. Registration stores the callback before adding it, removal invalidates it before removing it, and queued events must match both the current Activity and callback. Runtime verification remains open.

Android Lesson 9 subscription wiring is in `fde5693`. Source review confirmed that `26e7eea` corrected the initial-state assignment, routed the MethodChannel query through the one-shot helper, and synchronized the cached state when a listener subscribes without an Activity.

The example-only Android recording diagnostics screen is implemented. Its widget test passes and checks the three controls and empty log on launch.

Android 15+ physical-device recording checks were skipped. The one-shot query, initial stream event, change events, and cancellation remain unverified on physical hardware.

The iOS observer registers on the Flutter host scene and clears its registration on cancellation so a later subscription can register again.

iOS verification (13 December 2026): the example's debug simulator build and all eight package tests passed. The diagnostic clip confirms the idle query and initial stream value, cancellation in the example UI, and a fresh idle stream value after resubscription.

Lesson 11 source review (13 December 2026): the working-tree Swift observer changes passed arm64 iOS device-target type-checking. Physical capture, cancellation, and resubscription were skipped and remain unverified. Engine teardown also needs follow-up because Flutter requires publishing the plugin instance to deliver the detach callback.

Physical-device testing decision (13 December 2026): the maintainer chose to skip all Android and iOS physical-device tests. The physical-device acceptance criteria remain an unmet release gate.

Lesson 12.1 (13 December 2026): `e0f278a` publishes the iOS plugin instance. The native registry test passed on the iOS 26.5 Simulator. Actual blur removal on engine release remains pending.

Lesson 12.2 (13 December 2026): both RunnerTests passed on the iOS 26.5 Simulator at `8131325`. The regression test confirmed engine release and removal of the attached blur. The build reported that CocoaPods treated `PrivacyInfo.xcprivacy` as a source file.

Lesson 13.1 (13 December 2026): at `c00bea6`, the CocoaPods debug Simulator build passed and the plugin framework contains the privacy manifest. The SwiftPM-only host also built, but its app lacked the plugin manifest. A temporary copy with the resource declaration enabled produced the expected SwiftPM bundle.

Lesson 13.2 (13 December 2026): a SwiftPM-only Simulator host built against `4537fe2`. Its plugin bundle contains a valid privacy manifest matching the source, and the built host declares a minimum of iOS 15.0.

Lesson 14.1 (13 December 2026): `5830312` declares iOS 15.0 in the example Podfile. The locked CocoaPods install and debug Simulator build passed, and the built app declares a minimum of iOS 15.0. The automatic platform warning is gone. The separate CocoaPods Profile configuration warning remains.

Lesson 15.1: `fa9f1b2` implements `SecureShuffler` using `Random.secure()`. The focused permutation and list independence test passed.

Lesson 15.2: both shuffler tests and all 10 package tests passed at `36b31df`. The distribution sanity test covers every digit-position pair.

Lesson 16.1: `6ab4e6f` defines and exports the lifecycle policy. Library analysis was clean and all 10 package tests passed.

Lesson 17.1: `f6b09b6` exports the immutable keypad state. The layout snapshot test, library analysis, and all 11 package tests passed.

Lesson 17.2: `0ffbb03` adds immutable state updates and explicit error clearing. Library analysis, all three focused state tests, and all 13 package tests passed.

Lesson 18.1: `fb85e9f` initializes the controller and fixed-length buffer. Library analysis and all 15 package tests passed. The disposal path overwrites the buffer in source. Testing populated-buffer cleanup remains open.

Lesson 18.2 completed in `58d30c4` with guarded digit entry, locking and external state replacement protection. Library analysis, 7 controller tests and all 20 package tests passed. Capture guards were reviewed in source only.

Lesson 18.3 implemented in `80edd63`. Library analysis, 12 controller tests and all 25 package tests passed. Project analysis reported one unused import in `example/integration_test/plugin_integration_test.dart:12`.

Lesson 18.3.1 passed at `c360b70`. Library analysis was clean. All 14 controller tests and 27 package tests passed with assertions checking the removed slot and full-buffer cleanup on clear and disposal.

Lesson 18.4 completed at `c2aef40`. The corrected `setError` assignment resolved all four failures. Library analysis, 20 controller tests and all 33 package tests passed.

Lesson 18.5 completed at `93d43f6`. Library analysis, 25 controller tests and all 38 package tests passed. Source review confirmed that reshuffling leaves the PIN buffer untouched.

Lesson 18.6 completed at `3013dff`. Library analysis, 33 controller tests and all 46 package tests passed. Simulated capture events covered PIN cleanup, blocked input and independent application locks. Native event delivery and shield rendering remain separate checks.

Lesson 18.7 completed at `9e05be3`. The corrected inactivity condition resolved both failures. Library analysis, 45 controller tests and 58 package tests passed. Widget lifecycle integration remains open.

Lesson 18.8.1 passed at `fa3bbea` on December 14. Library analysis, 51 controller tests and 64 package tests passed. Source review found that the last tap can redirect completion to a different callback.

Lesson 18.8.2 completed at `de6f318` on December 14. Removing the final tap callback check fixed all three regressions. Library analysis, 56 controller tests and 69 package tests passed.

Lesson 18.8.3 passed at `edccb31` on December 14. Analysis of lib and test passed, along with 63 controller tests and 76 package tests including a duplicate invalid-digit case. Pending submission blocks input and respects independent locks.

Lesson 18.8.4 reviewed at `6465238` on December 14. The controller wipes the mutable buffer and drops its stored callback before invoking the handler. Analysis of lib and test passed. All 68 controller tests and 81 package tests passed, including a duplicate invalid-digit test. LCOV reported 100/100 lines and 49/51 branches for KeypadController, 9/9 lines and 2/2 branches for KeypadState, and 3/3 lines and 2/2 branches for SecureShuffler.

Lesson 18.9 passed at `39ff647` on December 14. The repeated clear and disposal tests cover both previously missed returns. Analysis of lib and test passed, as did all 69 controller tests and 82 package tests. LCOV reported 100/100 lines and 51/51 branches for KeypadController, 9/9 and 2/2 for KeypadState, and 3/3 and 2/2 for SecureShuffler. Project analysis still reports the unused import in `example/integration_test/plugin_integration_test.dart:12`.

Lesson 19.1 passed at `feadf13` on December 14. Analysis of lib and test, six widget tests and all 88 package tests passed. Both accessibility label modes passed in a bare WidgetsApp. The library has no Material or Cupertino imports.

Lesson 19.2 passed at `ed6f2e4` on December 14. Analysis of lib and test passed. All 93 package tests passed, including 11 widget tests. Four additional temporary tests verified timer restart, gesture cancellation and configuration changes. No Material or Cupertino imports were found in lib.

Lesson 20.1 passed at `6a2bdd2` on December 14. Analysis of lib and test passed, along with 16 widget tests and all 98 package tests. The grid follows the shuffled layout and hides during simulated capture. Native capture integration and the privacy shield remain pending.

Lesson 20.2 passed at `5984684` on December 14. Analysis of lib and test passed, along with 22 widget tests and all 104 package tests. In four additional temporary checks, a stable rebuild preserved the entry as intended. Changing the callback, replacing the controller or removing the keypad left an unfinished PIN in the old controller.

Lesson 20.3 passed at `b0e44a2` on December 14. Analysis of lib and test, 70 controller tests, 26 widget tests and all 109 package tests passed. Ownership cleanup covers replacement and unmount. Controller coverage is 104/104 lines and 53/54 branches.

Lesson 20.4 passed at `085ca98` on December 15. Analysis of lib and test, 71 controller tests, 31 widget tests and all 115 package tests passed. The disposal guard in clearIfOwnedBy is covered. KeypadController reached 104/104 lines and 54/54 branches. SecureScrambleKeypad reached 75/75 lines and 22/24 branches.

Lesson 20.5 passed at `2f78051` on December 15. Analysis of `lib/` and `test/` and all 120 package tests passed. Opt-in reshuffling preserves PIN order through submission. LCOV reported 106/106 lines and 54/54 branches for KeypadController, 10/10 and 3/3 for KeypadState, 3/3 and 2/2 for SecureShuffler, and 76/76 and 22/24 for SecureScrambleKeypad. No Material or Cupertino imports were found in `lib/`.

Lesson 20.6 passed at `34c7df0` on December 15. Analysis of `lib/` and `test/`, all 38 widget tests and all 125 package tests passed. Simulated lifecycle changes exercised all three policies and observer removal. SecureScrambleKeypad reached 83/83 lines and 24/26 branches. KeypadController retained 106/106 lines and 54/54 branches.

Lesson 20.7.1 reached the expected red stage on December 15 in the working tree based on `34c7df0`. Analysis of `lib/` and `test/` passed. Of 41 widget tests, 39 passed. The two new protection tests expected one and two enable calls respectively and both received none.

Lesson 20.7.2 passed at `ba23a87` on December 15. Analysis of `lib/` and `test/`, 43 widget tests and all 130 package tests passed. SecureScrambleKeypad reached 103/105 lines and 35/39 branches. KeypadController retained 106/106 lines and 54/54 branches. Four separate temporary checks passed for overlapping requests and platform errors. These fake-platform results cover Dart request ownership.

Lesson 20.7.3 passed at `8e0a91f` on December 15. Analysis of `lib/` and `test/`, all 47 widget tests and all 134 package tests passed. SecureScrambleKeypad reached 116/120 lines and 40/46 branches. KeypadController retained 106/106 lines and 54/54 branches. Three additional temporary fake-platform checks passed for query failures and stale results. Native verification remained pending.

Lesson 20.7.4 passed its planned tests at `b44c540` on December 16. Analysis of `lib/` and `test/`, all 52 widget tests and all 139 package tests passed. SecureScrambleKeypad reached 140/146 lines and 49/60 branches. Additional fake-platform checks reproduced unexpected stream completion leaving input visible, a saved digit callback accepting input after a monitoring error and a stale positive query restoring capture after a stop event.

Lesson 20.7.5a passed at `7806e34` on December 16. Analysis of `lib/` and `test/`, 54 widget tests and all 141 package tests passed. SecureScrambleKeypad reached 148/154 lines and 52/64 branches. KeypadController retained 106/106 lines and 54/54 branches. Unexpected stream completion and stale input are covered. A separate regression check reproduced a delayed positive query overriding a live stop event.

Lesson 20.7.5b passed at `c135de5` on December 16. A conflicting positive result triggers one confirmation while the grid stays hidden. Analysis of `lib/` and `test/`, 57 widget tests and all 144 package tests passed. SecureScrambleKeypad reached 155/161 lines and 54/67 branches. KeypadController retained 106/106 lines and 54/54 branches. Five temporary checks passed for errors, opt-out, disposal and controller replacement during confirmation.

Lesson 20.7.5c passed. At `eceaab2` on December 16, Flutter 3.47.9 analysis of `lib/` and `test/` passed in the actual checkout. All 58 widget tests and 145 package tests passed. The capture tests pump before checking restoration and cover both shield variants. LCOV recorded 145/167 package branches, including 56/69 for SecureScrambleKeypad and 54/54 for KeypadController. SecureScrambleKeypad covered 161/167 lines and KeypadController covered 106/106. No Material or Cupertino imports were found in `lib/`. The Phase 2 physical-device release gate remains unmet.

Lesson 20.8 reviewed at `e4be852` on December 17. Flutter 3.47.9 analysis of `lib/` and `test/`, 63 widget tests and all 150 package tests passed. LCOV reported 346/363 lines and 147/171 branches across the package, 167/173 and 58/73 for SecureScrambleKeypad, and 106/106 and 54/54 for KeypadController. No Material or Cupertino imports were found in `lib/`. The format check flagged `test/widget_test.dart`.

Four temporary checks passed for locking, active capture, disabled callbacks and disposal. Three others reproduced a saved custom key callback entering one digit after controller replacement, handler replacement or switching controllers from A to B and back to A. Physical-device checks remain skipped and the Phase 2 gate remains unmet.

Lesson 20.8.1 reviewed at `3bfb06e` on December 18. Flutter 3.47.9 analysis of `lib/` and `test/`, formatting of both changed Dart files, 66 widget tests and all 153 package tests passed. LCOV recorded 349/366 lines and 148/171 branches for the package, 170/176 and 59/73 for SecureScrambleKeypad, and 106/106 and 54/54 for KeypadController. All seven separate custom key checks passed.

Three temporary checks directly invoked a saved `DefaultKeyButton.onTap` after controller replacement, completion handler replacement or switching controllers from A to B and back to A. Each entered one unexpected digit. The default callback bypassed the version check.

Lesson 20.8.1 passed at `9eda7a7` on December 18. Default and custom keys now share the guarded callback. All six cases reject saved taps and accept fresh taps. Flutter 3.47.9 analysis of `lib/` and `test/`, formatting of both changed Dart files, 69 widget tests, 156 package tests and ten separate callback checks passed. LCOV recorded 348/365 lines and 147/170 branches for the package, 169/175 and 58/72 for SecureScrambleKeypad, and 106/106 and 54/54 for KeypadController. No Material or Cupertino imports were found in `lib/`. The Phase 2 physical-device gate remains unmet.

Lesson 20.9 passed at `e0bb5de` on December 18. Flutter 3.47.9 analysis of `lib/` and `test/`, formatting of both changed Dart files, 75 widget tests and all 162 package tests passed. LCOV recorded 355/372 lines and 150/174 branches across the package, 176/182 and 61/76 for SecureScrambleKeypad, and 106/106 and 54/54 for KeypadController. Both backspace variants passed ten additional saved callback checks covering controller replacement, switching back to the original controller, lock, disposal and pending protection. No Material or Cupertino imports were found in `lib/`. Physical-device checks remain skipped and the Phase 2 gate remains unmet.

Lesson 20.10 passed at `56a7d95` on December 18. Flutter 3.47.9 analysis of `lib/` and `test/`, formatting of both changed Dart files, 79 widget tests and 166 package tests passed. LCOV recorded 355/372 lines and 150/174 branches across the package, 176/182 and 61/76 for SecureScrambleKeypad, and 106/106 and 54/54 for KeypadController. Five additional checks passed for initial capture, live capture and restoration, monitoring failure, removing the action and activating Help while locked. No Material or Cupertino imports were found in `lib/`. Physical-device checks remain skipped and the Phase 2 gate remains unmet.

Lesson 20.11 local review on December 18. Analysis of `lib/` and `test/` reported two empty catches. Of 85 widget tests, 81 passed. The inverted mounted guard suppressed feedback in all four failing cases. The test helper also overrode the incorrect constructor default.

Lesson 20.11 passed at `5be8277` on December 18. Flutter 3.47.9 formatting of the widget sources and test file, analysis of `lib/` and `test/`, 86 tests in the widget file and all 173 package tests passed. LCOV recorded 368/385 lines and 156/181 branches across the package, 189/195 and 67/83 for SecureScrambleKeypad, 33/34 and 11/13 for DefaultKeyButton, and 106/106 and 54/54 for KeypadController.

Phase 4 final verification at `5be8277`: the bare WidgetsApp suite also passed with randomized seed 2111. No Material or Cupertino imports were found in `lib/`. An isolated Flutter 3.50.0 copy of the committed package passed analysis of `lib/` and `test/` and all 173 package tests after offline dependency resolution. Full checkout analysis on 3.47.9 still reports one unused import in the example integration test at line 12. The 3.27 floor, physical haptics and the Phase 2 device gate remain unverified.

Five extra checks passed for default and custom unmasked labels, missing and delayed platform feedback, and suppression of feedback for the left action, active capture and replaced handlers. Nine additional checks failed when directly invoking callbacks saved before a pause, an `onInactive` clear or a live capture start/stop cycle. The PIN initially cleared correctly. A saved custom digit then added one digit, and saved default and custom backspace callbacks deleted a fresh digit after restoration. Each action requested one impact. These checks used simulated events.

Lesson 20.12.1 reached the expected red stage at `623dffc` on December 18. Flutter 3.47.9 formatting of the widget sources and test file and analysis of `lib/` and `test/` passed. All three focused tests confirmed the PIN was cleared, then failed at `test/widget_test.dart:1977` with length 1 instead of 0 after invoking the saved tap. The widget file had 86 passes and 3 failures. The package run with branch coverage had 173 passes and the same 3 failures. LCOV recorded 368/385 lines and 156/181 branches. The physical-device gate remains unmet.

Lesson 20.12.2 passed at `b291251` on December 18. Flutter 3.47.9 formatting of the four changed Dart files, analysis of `lib/` and `test/`, 10 focused regressions, 76 controller tests, 96 tests in the widget file and 186 package tests passed. LCOV reported 379/396 lines and 159/186 branches for the package, 111/111 and 56/56 for KeypadController, 195/201 and 68/86 for SecureScrambleKeypad, and 33/34 and 11/13 for DefaultKeyButton.

Phase 4 closed at `b291251`. The bare WidgetsApp suite passed again with seed 2111. No Material or Cupertino imports were found under `lib/`. All 14 independent checks from the earlier review passed. Five more passed for preserved input during default inactivity and pause under `none`, direct capture, pause and recovery after a monitoring error. An isolated Flutter 3.50.0 copy of the committed library and tests passed analysis and all 186 tests. Flutter 3.27 and physical feedback remain unverified. The Phase 2 physical-device gate remains unmet.

Phase 5 baseline on December 18: the existing example launch test passed. Project-wide analysis reported one unused import at `example/integration_test/plugin_integration_test.dart:12`. Lesson 21.1 replaces the placeholder with a capture channel check and verifies the example UI with mocked capture results.

Lesson 21.1 passed at `cd07fa6` on December 18. On Flutter 3.47.9, both changed test files passed formatting and project-wide analysis found no issues. All four example widget tests and all 186 package tests passed. LCOV reported 379/396 lines and 159/186 branches. No Material or Cupertino imports were found under `lib/`. The Phase 1 analysis gate is closed.

The integration test passed on the iPhone 17 Pro Max simulator running iOS 26.5. The registered iOS channel returned a Boolean for `isScreenCaptured`. The build warned about a missing build name and number in `example/pubspec.yaml`. Android integration and physical capture behavior remain unverified. The Phase 2 physical-device gate remains unmet.

Lesson 21.2 local review on December 18 at `cd07fa6` plus working-tree changes. Five of six example tests passed. The navigation test reached diagnostics but found two MaterialApp widgets at `example/test/widget_test.dart:144`. The back navigation assertions did not run in that attempt.

Lesson 21.2 passed on December 18 at `6c3d0ca`. The diagnostics route returns its own Scaffold under the root MaterialApp. Flutter 3.47.9 formatting of the example library and widget tests, project-wide analysis, all six example tests and 186 package tests passed. LCOV recorded 379/396 lines and 159/186 branches. Two temporary checks passed for cancellation on repeated navigation and a late query after reopening. The native channel test passed again on the iPhone 17 Pro Max simulator running iOS 26.5. Missing example build name and number warnings remain. Physical-device checks remain skipped and the Phase 2 gate remains unmet.

Lesson 21.3 local review on December 18 at `6c3d0ca` plus working-tree changes. Nine of ten example tests passed, including retry, cancellation and capture. The prompt assertion at `example/test/widget_test.dart:208` failed because the header escapes the dollar sign before the PIN length. The correction was verified in the next commit.

Lesson 21.3 passed on December 18 at `8b619a9`. The header interpolates the configured PIN length. The login route disposes its controller and returns a Boolean result. The four login tests cover the prompt, incorrect PIN and successful retry, cancellation and simulated capture with recovery. On Flutter 3.47.9, formatting of the example library and tests, project-wide analysis and targeted analysis of `lib/` and `test/` passed. All 10 example tests passed in normal and shuffled order (seed 213). All 96 package widget tests and all 186 package tests passed. LCOV recorded 379/396 lines and 159/186 branches. No Material or Cupertino imports were found under `lib/`.

The native capture query returned a Boolean on the iPhone 17 Pro Max simulator running iOS 26.5. The example still lacks a build name and number. Physical-device checks remain skipped and the Phase 2 release gate remains unmet.

Lesson 21.4 passed on December 18 at `070cdfa`. The login indicators read the configured PIN length and entered count directly from the controller. During simulated capture the screen removes the indicator row and its semantics. Tests verified empty indicators on recovery and count-only semantics during entry. On Flutter 3.47.9, example formatting, project-wide analysis and targeted analysis of `lib/` and `test/` passed. All 15 example tests passed twice (normal order and seed 214). All 96 package widget tests and all 186 package tests passed. LCOV recorded 379/396 lines and 159/186 branches. The package import check passed.

The native capture query passed on the iPhone 17 Pro Max simulator running iOS 26.5. The example build still warns about the missing build name and number. Physical-device checks remain skipped and the Phase 2 release gate remains unmet.

Lesson 21.5 passed on December 18 at `ce9929d`. The sheet displays a fictional transfer. Cancel returns false and the home screen requires explicit true for approval. Tests covered the transaction details, cancellation, system back and reopening. PIN authorization remains pending. On Flutter 3.47.9, six example files passed formatting and both project-wide and targeted package analysis passed. All 19 example tests passed in normal and shuffled order (seed 215). All 96 package widget tests and all 186 package tests passed. LCOV recorded 379/396 lines and 159/186 branches. The headless import check passed.

The native capture query passed on the iPhone 17 Pro Max simulator running iOS 26.5. The build still warns about the missing example build name and number. Physical-device verification remains skipped and the Phase 2 release gate remains open.

Lesson 21.6 passed on December 18 at `87e2e4a`. Each `DemoPinEntry` owns and disposes its controller. Parents receive a verification callback without PIN data. The transaction tests covered successful approval, retry, simulated capture and cancellation followed by reopening. On Flutter 3.47.9, formatting of seven example files, project-wide analysis, targeted analysis of `lib/` and `test/` and the headless import check passed. All 23 example tests passed in normal and shuffled order (seed 216). All 96 package widget tests and all 186 package tests passed. LCOV recorded 379/396 lines and 159/186 branches.

The native capture query passed on the iPhone 17 Pro Max simulator running iOS 26.5. Flutter warned about missing build name and number. The built Runner bundle contained `1.0.0` and `1` despite the absence of an explicit example version. Lesson 21.7 will verify both the build output and the resulting bundle. Physical-device verification remains skipped and the Phase 2 release gate remains unmet.

Lesson 21.7 passed on December 18 at `4fbe221`. Only the private example declares `1.0.0+1`. The plugin remains at `0.0.1`. After offline dependency resolution, Flutter 3.47.9 built the debug iOS Simulator app without version overrides. Generated.xcconfig and the built Runner Info.plist both reported version `1.0.0` and build `1`. Neither missing metadata warning appeared during the build or the passing native capture query on the iPhone 17 Pro Max simulator running iOS 26.5.

Formatting of eight example files, project-wide analysis, targeted package analysis and the headless import check passed. All 23 example tests passed in normal and shuffled order (seed 217). All 96 package widget tests and 186 package tests passed. LCOV recorded 379/396 lines and 159/186 branches. The Simulator checks do not verify the CocoaPods Profile configuration or physical capture behavior. Physical-device checks remain skipped and the Phase 2 release gate remains unmet.

Lesson 22.1 was written and checked locally on December 18 against `4fbe221`. The README covers Android window protection and recording visibility, iOS blur and active capture signals, the scope of the keypad shield, accessibility tradeoffs and completed PIN handling. Review against the Kotlin, Swift and Dart sources, GitHub-flavored Markdown rendering, both local example links, whitespace checks and project-wide Flutter analysis passed. The combined documentation and recordings checklist item remains open until the recordings are available. Physical-device verification remains pending.

Lesson 22.1 passed review at `614c81a` on December 18. The README matched the native and Dart implementations. On Flutter 3.47.9, Markdown rendering, both local links, whitespace, formatting of eight example files, project-wide analysis, targeted package analysis and the headless import check passed. All 23 example tests passed twice (normal order and seed 221). All 96 package widget tests and all 186 package tests passed. LCOV recorded 379/396 lines and 159/186 branches. The iOS 26.5 Simulator capture query passed. Physical-device checks remain skipped and the Phase 2 release gate remains unmet.

Lesson 22.2 was written and verified locally on December 18. During review, `main` advanced to `91f7383`, which only added homepage and documentation links to `pubspec.yaml`. Both URLs returned HTTP 200. The pub.dev package endpoint returned HTTP 404, so the README documents installation from a sibling checkout. A temporary Flutter app resolved the YAML path dependency offline to the local `0.0.1` plugin. The extracted Dart snippet passed formatting and analysis and compiled in a debug bundle with a minimal host. The README rendered with both code blocks, the threat table and both local links intact. Project analysis and whitespace checks passed. This verifies compilation on Flutter 3.47.9. The SDK floor and a hosted installation remain unverified.

Lesson 22.2 passed review on December 18 at `af24651`. A fresh temporary Flutter app resolved the local path dependency offline and compiled the README widget. On Flutter 3.47.9, formatting, project and package analysis, Markdown rendering, local links, whitespace and the headless import check passed. All 76 controller tests, 96 package widget tests and 186 package tests passed. LCOV recorded 379/396 lines and 159/186 branches. All 23 example tests passed in normal and shuffled order (seed 222). The native capture query passed on the iPhone 17 Pro Max simulator running iOS 26.5.

Lesson 22.3 was written and verified locally on December 18 against `af24651`. The README explains controller and callback ownership, read-only state, input management, submission locks and lifecycle clearing. The example hides progress and errors during capture. Both README Dart snippets were combined as instructed in a temporary host. Formatting, analysis, debug bundle compilation, Markdown rendering, both local links and whitespace checks passed. Physical-device verification remains skipped and the Phase 2 release gate remains open.

Lesson 22.3 passed review on December 18 at `529e5ed`. The README matched the controller and widget behavior for callback ownership, locking, lifecycle changes and capture clearing. The documented path dependency resolved offline and the combined sample compiled in a temporary Flutter app. On Flutter 3.47.9, formatting, project and package analysis, Markdown rendering, local links, whitespace and the headless import check passed. All 76 controller tests, 96 package widget tests and 186 package tests passed. LCOV recorded 379/396 lines and 159/186 branches. All 23 example tests passed twice (normal order and seed 223). The native capture query passed on the iPhone 17 Pro Max simulator running iOS 26.5.

Lesson 22.4 was written and verified locally on December 18 against `529e5ed`. The README demonstrates `keyBuilder`, `backspaceBuilder`, `leftActionBuilder` and `screenCapturedBuilder` with a shared key style. It explains callback handling, the Clear action, masking, haptics and layout. The combined snippets passed formatting, analysis and Flutter debug bundle compilation in the temporary host. Rendering preserved all four tables and five code blocks. Both local links and whitespace checks passed. Physical-device checks remain skipped and the Phase 2 gate remains unmet.

Lesson 22.4 passed review on December 18 at `06af10f`. The four builder examples matched the widget callbacks, lock behavior and semantics. A fresh Flutter host compiled the combined sample from the README. On Flutter 3.47.9, formatting, project and package analysis, Markdown rendering, local links, whitespace and the headless import check passed. All 76 controller tests, 96 package widget tests and 186 package tests passed. LCOV recorded 379/396 lines and 159/186 branches. All 23 example tests passed in normal and shuffled order (seed 224). The native capture query passed on the iPhone 17 Pro Max simulator running iOS 26.5.

Lesson 22.5 was written and checked locally on December 18 against `06af10f`. The Android plugin compiles against SDK 36 with Java and Kotlin targets of 17. Offline debug Kotlin compilation and processing the example's main manifest passed. The merged manifest contains a minimum SDK of 24 and `android.permission.DETECT_SCREEN_RECORDING`. Warnings remain for deprecated build APIs and Kotlin plugin configuration, the ignored manifest package attribute and an unnecessary safe call in the Kotlin plugin at line 136.

SwiftPM and CocoaPods manifest inspection confirmed iOS 15.0 and the privacy resource for both. The example's Podfile, Runner settings and built Simulator app agree on iOS 15.0. The privacy manifest in the CocoaPods Simulator bundle matched the source. This review did not repeat the SwiftPM-only host build. The README rendered with four tables and six code blocks. All seven local links, shell syntax, whitespace and final project analysis passed. Physical-device verification remains skipped and the Phase 2 gate remains unmet.

Lesson 22.5 passed review at `966465a` on December 18. Android debug Kotlin compilation and manifest merging succeeded. The example manifest declares API 24 and the recording permission. SwiftPM and CocoaPods metadata both declare iOS 15.0 and the privacy resource. The iOS 26.5 Simulator capture query passed and the compiled privacy manifest matched the source. SwiftPM-only host compilation was not repeated. Existing Android warnings and the CocoaPods Profile issue remain open.

On Flutter 3.47.9, example formatting, project and package analysis, headless imports, the combined README debug bundle and Markdown checks passed. All 76 controller tests, 96 package widget tests and 186 package tests passed. LCOV recorded 379/396 lines and 159/186 branches. All 23 example tests passed in normal and shuffled order (seed 225).

Lesson 22.6 was completed locally on December 18 against `966465a`. A temporary host with a separate app identifier ran the committed example on an iPhone 17 Pro Max simulator with iOS 26.5. The driver checked the rejected login, successful retry and successful fictional transaction. The two GIFs in `doc/demo/` use a 50 fps export timebase with repeated frames during static intervals. Sampled frames were visually reviewed. The README rendered with five tables, seven code blocks and both GIFs. Seven section links, seven local file links, five external references and both shell snippets passed checks. The recordings show UI behavior only. Physical-device security checks remain skipped and the Phase 2 gate remains unmet.

Lesson 22.6 passed review on December 18 at `7f3809b`. Both committed GIFs decoded and visual inspection confirmed the login retry and approval outcomes. Five tables, seven code blocks, seven section anchors, seven local file links, both images and five external references passed checks. The combined README widget compiled in a fresh temporary app. Flutter 3.47.9 formatting, project and package analysis, 76 controller tests, 96 package widget tests and all 186 package tests passed. LCOV recorded 379/396 lines and 159/186 branches. All 23 example tests passed twice (normal order and seed 226). Android debug Kotlin compilation and manifest merging, SwiftPM and CocoaPods manifest inspection, the Simulator privacy file comparison and the iOS 26.5 native capture query passed. Android build warnings, the CocoaPods Profile configuration and physical-device security checks remain open.

Lesson 23 was configured locally on December 18 against `7f3809b`. The read-only GitHub Actions workflow runs on pull requests, pushes to main and manual dispatch. Each Flutter version runs independently. Actions are pinned to commit hashes. Each job retains its LCOV report for 14 days and runs only a publish dry run.

Actionlint 1.7.12 passed. The commands extracted from the workflow were executed in clean temporary copies on macOS with Flutter 3.47.9 and 3.50.0. Each resolved package and example dependencies, passed formatting of all 23 Dart files and analysis, passed 186 package and 23 example tests, produced line and branch coverage and returned zero publish dry-run warnings. The local run did not execute hosted actions or upload artifacts. At that point the first hosted run was pending. Review the archive's internal mentoring files and replace the LICENSE and CHANGELOG placeholders before release.

Lesson 23 passed review on December 18–19 at `c7c3ad3`. [Flutter CI run 1](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50307230881) passed every step on Flutter 3.47.9 and 3.50.0. Both LCOV archives matched this commit in the GitHub artifact metadata. The local workflow lint, README checks, Android debug Kotlin build and merged manifest, SwiftPM and CocoaPods manifests, iOS 26.5 Simulator capture query and packaged privacy manifest comparison passed. Physical-device security remains unverified.

Lesson 24 documented the public API locally on December 19. The comments explain controller ownership, completion and cleanup, lock and capture behavior, lifecycle policy, builders and accessibility. The generated README page now uses GitHub links for seven source files and both demo images. All nine returned HTTP 200. `dart doc --validate-links` produced one public library, zero warnings and zero errors. All 54 index entries have descriptions. An isolated audit with `public_member_api_docs` and `comment_references` passed. The library diff contains only documentation and blank lines. No application or test files changed.

The checkout on Flutter 3.47.9 passed formatting, project and targeted analysis, 76 controller tests, 96 widget tests, all 186 package tests and all 23 example tests in normal and shuffled order (seed 24). A temporary copy with Flutter 3.50.0 passed formatting, analysis and both full suites. Both SDKs recorded 379/396 lines and 159/186 branches. The checkout publish dry run reported one warning for the uncommitted changes. Temporary copies of the same files passed with zero warnings on both SDKs. The Flutter 3.27 floor and physical-device checks remain open.

Lesson 24 passed review on December 19 at `e076c68`. [Flutter CI run 2](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50416755810) passed every step on Flutter 3.47.9 and 3.50.0. Each coverage artifact identified the reviewed commit. The checkout passed actionlint, formatting, analysis, the controller and widget suites, 186 package tests and 23 example tests in normal and shuffled order (seed 24). Dartdoc verified 54 descriptions and targets with zero warnings and errors. All seven section links, seven source links and both GIFs passed. The clean checkout publish dry run reported zero warnings. Android debug compilation and manifest merging, SwiftPM and CocoaPods manifest inspection, the iOS 26.5 Simulator capture query and the built privacy manifest comparison passed.

Lesson 25 was implemented locally on December 19. The package and example share Flutter lints, strict casts, strict inference, strict raw types and checks for dynamic calls, unresolved documentation references and unawaited futures. The package also requires public API documentation. The unpublished example app inherits the shared configuration with only that documentation rule disabled. Neither the Dart files nor the workflow changed.

On Flutter 3.47.9 in the checkout and 3.50.0 in a temporary copy, formatting, project analysis, separate example analysis, 186 package tests and 23 example tests passed. Each SDK recorded 379/396 lines and 159/186 branches. The checkout also passed targeted analysis, 76 controller tests, 96 widget tests and the shuffled example suite (seed 25). In isolated samples, both SDKs reported exactly seven expected diagnostics in the library and six in the example. Hosted CI for Lesson 25 was pending at the time of this local check.

Lesson 25 passed review on December 19 at `067f8e0`. [Flutter CI run 3](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50417529519) passed every step on Flutter 3.47.9 and 3.50.0. Job logs confirm 23 Dart files formatted with no changes, clean analysis, 186 package tests, 23 example tests, successful LCOV uploads and zero publish dry-run warnings on each SDK. The strict analysis configuration is committed; Lesson 25 is complete. No physical-device checks, native builds or Flutter 3.27 checks were performed by this CI run.

---

* **Package Name:** `secure_scramble_keypad`
* **Organization / Namespace:** `dev.pschkllr` (`dev.pschkllr.secure_scramble_keypad`)
* **Target Platforms:** Android & iOS (graceful no-op fallback on Web/Desktop)
* **SDK Floor:** Dart `>=3.6.0 <4.0.0` | Flutter `>=3.27.0`

---

## 1. Overview & Threat Model

`secure_scramble_keypad` is a lightweight, enterprise-ready Flutter plugin designed for fintech, digital banking, and high-security applications. It mitigates shoulder surfing, smudge attacks, accessibility-tree scraping, and unauthorized screen capture by combining a cryptographically randomized keypad layout with native OS screen-privacy controls.

### Platform Security Guarantees (v1.0 Threat Model)
To remain transparent for fintech security audits, `README.md` will explicitly document platform-level boundaries:
* **Android:** Blocks screenshots, screen recordings, and recents-switcher previews at the OS compositor level via `WindowManager.LayoutParams.FLAG_SECURE`, plus real-time screen-recording detection on Android 15+ (API 35+).
* **iOS:** Protects the app switcher with a native `UIVisualEffectView` blur overlay and detects active screen recording or AirPlay mirroring via native capture APIs, immediately clearing the PIN buffer and replacing the keypad with a privacy shield in Dart. *(Dynamic `UITextField` root-window reparenting is deliberately omitted in v1.0 to avoid touch-routing and keyboard-focus regressions across iOS releases.)*

---

## 2. Compatibility & Architectural Decisions

To maximize real-world adoption across Malaysian and global fintech engineering teams (which typically trail bleeding-edge SDK releases by 6–12 months), v1.0 prioritizes stability, clean audits, and zero UI-library lock-in:

* **Broad SDK Floor:** Targets `sdk: ">=3.6.0 <4.0.0"` and `flutter: ">=3.27.0"` instead of locking to Flutter 3.50+.
* **Zero `material.dart` / `cupertino.dart` Imports:** Built strictly on `package:flutter/widgets.dart`, `package:flutter/foundation.dart`, and `package:flutter/services.dart`. This eliminates `material.dart` deprecation warnings and theme conflicts in Flutter 3.50+ (`material_ui`) apps while staying 100% compatible with older SDKs.
* **Single-Package Platform Interface:** Houses `SecureScrambleKeypadPlatform` (extending `PlatformInterface` from `plugin_platform_interface`) inside `lib/src/platform/` and re-exports it from `lib/secure_scramble_keypad.dart` so consumers can mock it in widget tests. This keeps v1.0 simple while allowing a drop-in swap to a federated package or Direct Native Interop (`JNIgen`/`FFIgen`) in v2.0 without breaking the public API.
* **Dual Channel Transport (`MethodChannel` + `EventChannel`):** Uses `MethodChannel` for lifecycle protection toggles and one-shot capture queries, paired with an `EventChannel` broadcast stream for real-time screen-capture notifications. Unsupported platforms catch `MissingPluginException` and safely degrade to no-ops.
* **Swift Package Manager (SwiftPM) First:** Ships full SwiftPM support from day one, with `ios/secure_scramble_keypad.podspec` pointing directly to the SwiftPM source directory so there is only one copy of Swift code to maintain.

---

## 3. System Architecture

The package is structured into four decoupled layers:

### A. Platform Interface & Channel Contract (`lib/src/platform/`)
Re-exported publicly for mocking and extensibility:
* **Method Channel:** `'secure_scramble_keypad/methods'`
  * `Future<void> enableScreenProtection()`
  * `Future<void> disableScreenProtection()`
  * `Future<bool> isScreenCaptured()` retains the legacy one-shot query.
  * `Future<ScreenProtectionStatus?> getScreenProtectionStatus({bool requireMonitoring = false})` checks the native request, host window, optional listener and capture state. Existing platform subclasses inherit a null status.
* **Event Channel:** `'secure_scramble_keypad/events'`
  * `Stream<bool> get onScreenCaptureChanged` *(shared broadcast stream emitting `true` when recording/mirroring starts and `false` when it stops)*
* Web and desktop keep the no-op fallback. Missing mobile registration throws on enable and returns `unavailable` for status. A missing legacy capture query still returns `false`.

### B. Native Security Layer (Android & iOS)

#### Android (Kotlin — `dev.pschkllr.secure_scramble_keypad`)
* Implements `FlutterPlugin`, `ActivityAware`, `MethodCallHandler`, and `EventChannel.StreamHandler`.
* **Reference-Counted `FLAG_SECURE` Preservation:**
  * Tracks `activeProtectionCount` (int) and `wasSecureBeforePlugin` (boolean).
  * On `0 -> 1` (`enableScreenProtection`): inspects `(window.attributes.flags and FLAG_SECURE) != 0`, stores the result in `wasSecureBeforePlugin`, and applies `window.addFlags(FLAG_SECURE)` on the UI thread if not already set.
  * On `1 -> 0` (`disableScreenProtection`): clears `FLAG_SECURE` **only** if `!wasSecureBeforePlugin`, guaranteeing the plugin never weakens app-wide protection during route transitions or disposal.
* **Configuration Changes:** On `onReattachedToActivityForConfigChanges`, re-applies `FLAG_SECURE` if `activeProtectionCount > 0`.
* **Screen Recording Detection:** On API 35+ (Android 15+), registers `WindowManager.addScreenRecordingCallback` and forwards state changes to the `EventChannel` (unregistered cleanly on `onCancel` and `onDetachedFromActivity`). On API < 35, `isScreenCaptured()` returns `false`.
* Supports modern toolchains (AGP 9.1.0+, Target SDK 36).

#### iOS (Swift — SwiftPM + CocoaPods)
* Implements `FlutterPlugin` and `FlutterStreamHandler`, using the same `activeProtectionCount` counter.
* **App-switcher blur.** While `activeProtectionCount > 0`, use the owning Flutter view's window. Observe its scene's deactivation and activation, with application lifecycle events for pre-scene hosts. Remove the old overlay when the view moves.
* **Capture Detection (Zero Deprecation Warnings):**
  * On iOS 17+, queries and observes `UIWindowScene.traitCollection.sceneCaptureState`.
  * On iOS 15–16, queries `windowScene.screen.isCaptured` and observes `UIScreen.capturedDidChangeNotification`.
  * Emit the current host reading on subscription and reattachment. Wait for a host before streaming. Return `host_unavailable` for an unattached query.
* **Clean Teardown:** Remove blur on foreground activation, when `activeProtectionCount` reaches `0`, or on engine detach. Keep application lifecycle and legacy capture notifications for the plugin lifetime, with protection-count and event-sink guards; a zero protection count must not disable capture streaming. Remove scene trait registration on stream cancellation, scene replacement, engine detach or deinit. Remove notification observers on engine detach/deinit and reset the capture/protection state on detach. Retain the detached overlay until main-thread removal completes.

### C. State & Security Controller Layer (Pure Dart)
Zero external state-management dependencies (`ValueNotifier` + `ListenableBuilder` only):
* **`KeypadController`:** Extends `ValueNotifier<KeypadState>` and exposes `lock()`, `unlock()`, `clear()`, `setError(String? message)`, and `reshuffle()`.
* **Cryptographic Shuffle (`SecureShuffler`):** Uses `Random.secure()` (Fisher–Yates via `List.shuffle(Random.secure())`) on initialization and optionally after every digit entry (`scrambleAfterEveryTap: true`).
* **Memory Hygiene:** Stores in-progress digits in a mutable `List<int>` rather than concatenating immutable Dart `String` instances on every tap. Overwrites every buffer slot with `0` immediately on `clear()`, backgrounding, capture detection, or `dispose()`.
* **Race-Condition Guards:** Automatically ignores rapid taps once `enteredLength == pinLength` or while `isLocked == true` to prevent double-submission before async handlers run.
* **Lifecycle Clearing Policy (`KeypadLifecycleClearPolicy`):**
  * `none`: Never clears automatically on lifecycle transitions.
  * `onBackground` *(default)*: Clears on `hidden`, `paused`, or `detached` — safe when Face ID / Touch ID system sheets trigger `inactive`.
  * `onInactive`: Also clears on `inactive` (Control Center, notification shade, incoming call banner, or biometric prompts).

### D. Headless Presentation Layer (`widgets.dart` Only)
* Renders a customizable 4x3 keypad grid built exclusively with `package:flutter/widgets.dart`.
* **Standalone Styling (No Yellow Underlines):** Default keys explicitly specify `TextStyle(decoration: TextDecoration.none, color: Color(0xFF111827), fontSize: 22, fontWeight: FontWeight.w500)` so the widget renders cleanly even inside a bare `WidgetsApp` without `Material`.
* **Anti-Shoulder-Surfing Defaults:**
  * `enableVisualTapFeedback: false` by default (suppresses tap flash highlights so bystanders cannot read pressed keys; opt-in via parameter or custom `keyBuilder`).
  * `enableHaptics: true` by default (`HapticFeedback.lightImpact()`).
* **Accessibility Protection:** `maskSemantics: true` by default — wraps default digit buttons in `Semantics(button: true, label: 'Keypad key', excludeSemantics: true)` so digit values (`0`–`9`) are never exposed to OS accessibility scrapers, while allowing WCAG-strict apps to pass `maskSemantics: false`.
* **Screen-Capture Privacy Shield:** When `isScreenCaptured` becomes `true`, immediately clears the buffer, locks input, and displays a default privacy message or custom `screenCapturedBuilder`.
* **Full Customization Hooks:** Exposes `keyBuilder`, `backspaceBuilder`, `leftActionBuilder`, `screenCapturedBuilder`, `spacing`, and `childAspectRatio`.

---

## 4. Public API Preview

```dart
enum KeypadLifecycleClearPolicy {
  /// Never automatically clears the PIN on lifecycle transitions.
  none,

  /// Clears on hidden, paused, or detached (default — safe for Face ID / Touch ID).
  onBackground,

  /// Also clears on inactive (Control Center, call banners, biometric prompts).
  onInactive,
}

class TransactionApprovalSheet extends StatefulWidget {
  const TransactionApprovalSheet({super.key});

  @override
  State<TransactionApprovalSheet> createState() => _TransactionApprovalSheetState();
}

class _TransactionApprovalSheetState extends State<TransactionApprovalSheet> {
  final _controller = KeypadController(pinLength: 6);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleCompleted(String pin) async {
    _controller.lock();
    try {
      final isValid = await AuthorizationService.verifyPin(pin);
      if (!mounted) return;
      if (isValid) {
        Navigator.of(context).pop(true);
      } else {
        _controller.setError('Invalid PIN');
        _controller.clear();
      }
    } finally {
      if (mounted) _controller.unlock();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SecureScrambleKeypad(
      controller: _controller,
      scrambleAfterEveryTap: true,
      enablePlatformSecurity: true,
      enableVisualTapFeedback: false,
      enableHaptics: true,
      maskSemantics: true,
      lifecycleClearPolicy: KeypadLifecycleClearPolicy.onBackground,
      onCompleted: _handleCompleted,
      screenCapturedBuilder: (context) => const Center(
        child: Text(
          'Screen recording detected. Keypad hidden for your security.',
          style: TextStyle(decoration: TextDecoration.none),
        ),
      ),
      keyBuilder: (context, digit, onTap, isLocked) {
        return CustomBankKey(
          label: '$digit',
          onTap: isLocked ? null : onTap,
        );
      },
    );
  }
}
```

---

## 5. Folder Structure

```text
secure_scramble_keypad/
├── android/
│   ├── build.gradle
│   └── src/main/kotlin/dev/pschkllr/secure_scramble_keypad/
│       └── SecureScrambleKeypadPlugin.kt
├── ios/
│   ├── secure_scramble_keypad/
│   │   ├── Package.swift                  # SwiftPM manifest
│   │   └── Sources/secure_scramble_keypad/
│   │       └── SecureScrambleKeypadPlugin.swift
│   └── secure_scramble_keypad.podspec     # Points to SwiftPM Sources/ (single source of truth)
├── lib/
│   ├── secure_scramble_keypad.dart        # Public barrel export (includes platform interface)
│   └── src/
│       ├── platform/
│       │   ├── platform_interface.dart
│       │   └── method_channel_keypad.dart
│       ├── controller/
│       │   ├── keypad_controller.dart
│       │   ├── keypad_state.dart
│       │   ├── keypad_lifecycle_clear_policy.dart
│       │   └── secure_shuffler.dart
│       └── widgets/
│           ├── secure_scramble_keypad.dart
│           └── default_key_button.dart
├── test/
│   ├── method_channel_test.dart
│   ├── shuffler_test.dart
│   ├── controller_test.dart
│   └── widget_test.dart
├── example/                               # Banking approval sheet + full-screen PIN demo
├── .github/workflows/ci.yml               # Format, analyze, test, dry-run publish
├── analysis_options.yaml
├── pubspec.yaml
├── CHANGELOG.md
├── LICENSE
└── README.md
```

---

## 6. Phased Implementation Plan

### Phase 1: Project Scaffold & Platform Interface (Days 1–2)
- [x] Initialize plugin template:
  ```bash
  flutter create --template=plugin --platforms=android,ios --org dev.pschkllr secure_scramble_keypad
  ```
- [x] Configure `pubspec.yaml` with `sdk: ">=3.6.0 <4.0.0"`, `flutter: ">=3.27.0"`, and `plugin_platform_interface`.
- [x] Set up SwiftPM (`ios/secure_scramble_keypad/Package.swift`) and update `ios/secure_scramble_keypad.podspec` to reference `secure_scramble_keypad/Sources/secure_scramble_keypad/**/*`.
- [x] Implement `SecureScrambleKeypadPlatform` and `MethodChannelSecureScrambleKeypad` covering `MethodChannel('secure_scramble_keypad/methods')`, `EventChannel('secure_scramble_keypad/events')`, and graceful `MissingPluginException` fallbacks.
- [x] Re-export `SecureScrambleKeypadPlatform` from `lib/secure_scramble_keypad.dart`.
- [x] Write `test/method_channel_test.dart` using `TestDefaultBinaryMessengerBinding`.
- **Exit Gate: PASSED.** Channel tests pass; `flutter analyze` is clean; zero `material.dart` / `cupertino.dart` imports exist in `lib/`.

### Phase 2: Native Security Implementations (Days 3–5)
- [x] **Android (`SecureScrambleKeypadPlugin.kt`) — implementation present:**
  - [x] Implement `FlutterPlugin`, `ActivityAware`, `MethodCallHandler`, and `EventChannel.StreamHandler`.
  - [x] Implement reference-counted `enableScreenProtection` / `disableScreenProtection` with `wasSecureBeforePlugin` preservation on the default main-thread channel.
  - [x] Handle `onReattachedToActivityForConfigChanges` and teardown on `onDetachedFromActivity`.
  - [x] Wire Android 15+ (API 35+) `WindowManager.addScreenRecordingCallback` into the `EventChannel`.
  - [x] Declare `DETECT_SCREEN_RECORDING` permission and provide the one-shot query, initial stream state, callback removal and stale-event guards.
- [x] **iOS (`SecureScrambleKeypadPlugin.swift`) — implementation present:**
  - [x] Implement reference-counted `UIVisualEffectView` blur overlay bound to the Flutter view and its host scene.
  - [x] Implement `isScreenCaptured` and `EventChannel` streaming using `sceneCaptureState` (iOS 17+) with `UIScreen.capturedDidChangeNotification` fallback (iOS 15–16).
  - [x] Publish the plugin instance for engine detach and remove the retained blur on detach (Simulator regression test passed at `8131325`).
  - [x] Verify successful debug Simulator builds under both SwiftPM and CocoaPods and package the privacy manifest (recorded at `4537fe2` and `5830312`).
- **Verification / follow-up (not complete):**
  - [x] Android debug Kotlin compilation and merged-manifest verification.
  - [x] iOS Simulator native query and idle subscription flow.
  - [x] Add native example debug build and warning diagnostics CI (Lesson 28.2 implementation).
  - [x] Reproduce and categorize native example warnings across the four baseline builds (`9f4816d`).
  - [x] Implement targeted manifest, Kotlin and CocoaPods Profile configuration cleanup plus CI regression checks.
  - [x] Verify both CocoaPods Profile settings and targeted warning guard on hosted CI (`51fbfc7`).
  - [x] Verify revised Android manifest/source warning checks on hosted CI (`155d5b4`).
  - [ ] Verify clean (warning-free) native builds; compatibility-layer and Xcode toolchain diagnostics remain documented.
  - [x] Reconcile iOS observer lifetimes with the architectural acceptance criteria and remove duplicate detach cleanup (Lesson 28.3 implementation).
  - [x] Execute the four native iOS Simulator lifecycle regression tests in hosted CI (`f4e9fe5`, Lesson 28.3 verification).
  - [x] Record maintainer-reported successful normal Android example physical-device testing (Galaxy A16 5G, API 36).
  - [x] A08 and A11 physical API 36 native fixture: host `FLAG_SECURE` preservation and reference-counting passed.
  - [x] A09 partial: genuine Activity recreation, direct ActivityAware dispatch, callback replacement/cancellation and flag restoration passed.
  - [x] A10 partial: permission-omitted API 36 native fixture passed idle query/stream and screenshot protection/release.
  - [ ] Complete case-level full Flutter embedding lifecycle dispatch, screenshot/recording and capture-positive shield evidence, live recording transitions, and API 24–34 coverage.
  - [ ] Verify iOS physical-device app-switcher blur, active recording/mirroring, legacy and scene capture paths, cancellation and resubscription.
- **Exit Gate: UNMET.** Required: verification on physical Android & iOS devices (screenshots blocked on Android; app-switcher blurred and recording events stream reliably on iOS; host `FLAG_SECURE` preserved). Normal Android example tests were reported successful on one API 36 phone; direct native host/reference-count, recreation and permission-omitted fixture assertions passed in their stated scope. Remaining full embedding/live-capture/older Android and physical iOS checks remain open. Implementation and successful debug builds alone do not close this gate.

### Phase 3: Core Dart Controller & Security Logic (Days 6–7)
- [x] Implement `SecureShuffler` using `Random.secure()` with distribution sanity tests.
- [x] Implement `KeypadLifecycleClearPolicy` enum and immutable `KeypadState` (`layout`, `enteredLength`, `isLocked`, `errorMessage`, `isScreenCaptured`).
- [x] Implement `KeypadController` extending `ValueNotifier<KeypadState>`:
  - [x] Mutable `List<int>` PIN buffer with explicit zero-fill on `clear()` and `dispose()`.
  - [x] Strict lock and length guards preventing double-submission and post-dispose mutations.
- [x] Write `test/shuffler_test.dart` and `test/controller_test.dart`.
- **Exit Gate: PASSED.** 100% unit test coverage on controller state transitions, buffer zeroing, locking, and shuffle integrity. Latest recorded controller coverage: 111/111 lines and 56/56 branches.

### Phase 4: Headless UI Layer (`widgets.dart` Only) (Days 8–10)
- [x] Build `DefaultKeyButton` with explicit `TextDecoration.none` typography, configurable `enableVisualTapFeedback` (default `false`), and `maskSemantics` (default `true`).
- [x] Build `SecureScrambleKeypad` stateful widget:
  - [x] Hook `WidgetsBindingObserver` respecting `KeypadLifecycleClearPolicy`.
  - [x] Request `enableScreenProtection()` on mount and when platform security becomes enabled.
  - [x] Query `isScreenCaptured()` before displaying the protected keypad.
  - [x] Subscribe to `onScreenCaptureChanged` when `enablePlatformSecurity` is true.
  - [x] On capture detection (`true`), wipe PIN buffer, lock input, and render default shield or `screenCapturedBuilder`.
  - [x] Balance each successful enable with `disableScreenProtection()` on disposal or opt-out, including delayed completions.
  - [x] Cancel the capture subscription on disposal or opt-out.
  - [x] Expose `keyBuilder`, `spacing` and `childAspectRatio`.
  - [x] Expose `backspaceBuilder`.
  - [x] Expose `leftActionBuilder`.
  - [x] Expose `enableHaptics`.
- [x] Write `test/widget_test.dart` mounted inside a bare `WidgetsApp` (no `MaterialApp`) covering rendering, scrambling after tap, locked state, lifecycle policies (`onBackground` vs. `onInactive`), screen-capture shield toggling, and custom builders.
- **Exit Gate: PASSED.** All widget tests pass inside bare `WidgetsApp`; static check confirms zero Material/Cupertino imports in `lib/`.

### Phase 5: Example App, CI/CD & `pub.dev` Polish (Days 11–14)
- [x] Build `example/` demonstrating a banking transaction approval modal sheet and a full-screen PIN login screen.
- [x] Document the Android vs. iOS threat model clearly in `README.md` alongside high-FPS GIFs/recordings.
- [x] Configure `.github/workflows/ci.yml` (`dart format --set-exit-if-changed`, `flutter analyze`, `flutter test --coverage`, `dart pub publish --dry-run`).
- [x] Complete Dartdoc comments on all public APIs and validate generated links.
- [x] Configure strict analysis for the package and example and verify the rules on both CI SDKs.
- [x] Verify the Lesson 25 commit in hosted CI on Flutter 3.47.9 and 3.50.0 (format, analysis, 186 package tests, 23 example tests, LCOV upload and zero-warning publish dry run).
- [x] Replace the placeholder `CHANGELOG.md` with an accurate unreleased feature and limitation summary (Lesson 26.1 implementation).
- [x] Verify the updated development-version changelog in the publish dry run (CI at `7f52616`, zero warnings on both SDKs).
- [x] Align the changelog heading with the approved beta candidate version `0.1.0-beta.1`.
- [x] Complete `LICENSE` with the selected MIT license (`e8bb1a8`).
- [x] Review development-version package archive and exclude development-only files (`4b4521a`, verified by CI run 9).
- [x] Replace placeholder native metadata and align development versions to `0.0.1` (`fa0878a`); Ruby syntax and hosted CI passed.
- [x] Implement the separate minimum Flutter 3.27.0 consumer smoke-test workflow (Lesson 27.1).
- [x] Verify consumer smoke test on Flutter 3.27.0 / Dart 3.6.0 in hosted CI (`8f1180a`).
- [x] Extend minimum-SDK CI to reuse all existing package tests in the isolated consumer (Lesson 27.2 implementation).
- [x] Verify the expanded minimum-SDK package suite: 187 tests passed on Flutter 3.27.0 / Dart 3.6.0 at `e871e24`.
- [x] Add isolated native consumer build checks (Android and CocoaPods on 3.27.0/3.50.0; SwiftPM on 3.50.0).
- [x] Verify iOS CocoaPods host builds on Flutter 3.27.0 and 3.50.0 and SwiftPM host build on 3.50.0 (Xcode 26.6; `e9303cf`), including the privacy manifest.
- [x] Verify both Android native host builds after host classpath alignment (`d7772f9`): 3.50.0 generated toolchain and 3.27.0 with API 36-compatible AGP 8.10.1/Gradle 8.11.1/KGP 2.2.21/JDK 17.
- [x] Document evidence-backed SDK floors and native host prerequisites/limitations (Lesson 27.4).
- [x] Review release readiness and document unmet stable-release gates (Lesson 29.1).
- [x] Confirm `0.1.0-beta.1` experimental prerelease candidate and release scope with the maintainer; stable gate remains unmet.
- [x] Align package metadata and example path-dependency lockfiles with `0.1.0-beta.1` (Lesson 29.2 implementation).
- [x] Prepare physical-device verification checklist; initial Android example group result recorded on December 19, 2026.
- [x] Verify beta candidate code/metadata CI, package quality and zero-warning dry runs (`f9a3835`, 13/13 jobs).
- [x] Verify documentation-updated beta archive/dry run at `e18edc9` (both regular CI jobs, quality 160/160).
- [ ] Reverify latest evidence/documentation changes before first upload.
- [x] Prepare stable-release acceptance and publication checklist (Lesson 29.4); no stable version bump or upload.
- [ ] First public beta upload to pub.dev by the maintainer.
- [x] Add an independent `pana` package quality workflow (Lesson 28.1 implementation).
- [x] Verify package quality targeting a 160/160 `pana` score: achieved 160/160 with `pana` 0.23.20 at `71131ec`.
- [ ] Verify zero warnings across the declared Flutter 3.27 / Dart 3.6 floor and Flutter 3.50+ (`material_ui` host compatibility); the isolated minimum SDK passed the complete Dart package suite and supported native consumer build checks, but the root development toolchain and modern example at the floor and warning-free native example builds remain unverified.
- [ ] Close or explicitly revisit the native acceptance gate before release; repeat green CI and a zero-warning publish dry run on the final release candidate.
- **Exit Gate: PARTIAL.** Latest CI is green and both current SDKs pass `dart pub publish --dry-run` with zero warnings. Development packaging and licensing are complete; beta candidate version selected and aligned, 13/13 candidate jobs passed; documentation-updated beta verification passed at `e18edc9`; updated fixture evidence docs checks and publication confirmation pending. Remaining root/example native warning checks and physical-device acceptance remain open; not yet ready for v1.0.0 release.