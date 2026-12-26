# v1.0.1 patch release checklist

[Version 1.0.0](https://pub.dev/packages/secure_scramble_keypad/versions/1.0.0) is published. The patch addresses #7 and #8. The example app keeps its independent version. The physical verification items below remain open under #12 and #13.

- [x] Confirm the package, Android, podspec and example dependency versions agree. Verify the CocoaPods checksum.
- [ ] Check the exact candidate on both development SDKs, minimum SDK, package quality and native builds. Review the archive and require a clean publish dry run.
- [ ] After release approval, verify the final commit and registry state before uploading. Confirm the public version and clean consumer installation, then complete the matching tag and GitHub Release.
- [ ] Update the public documentation with verified links and release status.

**Physical follow-up (2026-12-26):** [API 37 release-mode evidence](verification/android_api37_2026-12-26.md) records actual app-only MediaProjection diagnostics, cancellation/resubscription and retained Flutter-engine lifecycle verification on commit `1135b4a124acaacbbb1054d41a507ee912bf9771`. All 25 native assertions and 10 sampled screenshot checks passed. A02, A05, A09 live-capture scope, and A10 older OS/live-capture scope remain incomplete. #12 and #13 stay open; the historical checklist below is not a current-candidate hardware qualification. Re-run affected paths on the final candidate.

# v1.0.0 historical checklist

The status and upload instructions below record the original preparation of 1.0.0 and are superseded by its published listing.

**Status: maintainer-approved first stable API release, candidate checks passed; authenticated upload pending.** On December 19, 2026 the maintainer explicitly elected to release `1.0.0` with the unverified hardware scope disclosed. The hardware security acceptance criteria below remain unmet; stable API versioning is not security certification or production verification. No hardware check is marked passed solely because the package is stable.

## 1. Current verified evidence

- [x] Dart controller/headless UI implementation, 186 package and 23 example tests on both Flutter 3.47.9/3.50.0; minimum Flutter 3.27.0/Dart 3.6.0 isolated consumer suite 187 tests.
- [x] Beta candidate `f9a3835`: 13/13 hosted jobs, five native consumer builds, four native example builds, four iOS Simulator lifecycle tests, pana 160/160, zero-warning publish dry runs.
- [x] Maintainer-reported normal Android example tests on A16 API 36.
- [x] [Physical API 36 direct native fixture](verification/android_api36_2026-12-19.md): 22 assertions and 10 sampled screenshots passed, host flag and reference counting, genuine Activity recreation with manually dispatched plugin callbacks and permission-omitted idle path.
- [x] Documentation-updated beta `e18edc9`: both regular CI jobs and pana passed.
- [x] Final `1.0.0` candidate automated verification: All 13 hosted candidate jobs passed at `9b1fe01`: [Flutter CI](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50458857344), [minimum SDK](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50458857338), [package quality](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50458857327) (160/160), [native consumer builds](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50458857365) and [native example builds/lifecycle tests](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/50458857399). Local dry run passed (87 KB compressed, zero warnings). The authenticated upload was attempted but Dart could not refresh credentials in the restricted workspace; pub.dev still returned only `0.1.0-beta.1`. Maintainer's authenticated terminal upload and public version confirmation remain pending.
- [x] Confirmed `0.1.0-beta.1` live via the pub.dev package API on December 19, 2026.

## 2. Outstanding physical security acceptance and compatibility follow-up

| Gate | Required evidence | Status |
|---|---|---|
| Android A01–A07 | Case-by-case live recording and screenshot behavior, capture-positive shield, query/stream cancellation/resubscribe, background clearing | Partial: maintainer group report only |
| Android A08/A11 | Host flag and reference-count fixture | Passed in API 36 direct native fixture; repeat on final candidate |
| Android A09 | Actual Flutter embedding detach/reattach with retained engine, including live-capture changes and cleanup | Partial: genuine Activity recreation with manually driven native callback passed |
| Android A10 | API 24–34 physical compatibility and permission-omitted behavior | Partial: permission-omitted idle query/stream/protection passed on API 36; older API and live-capture evidence pending |
| iOS 17+ | Physical I01–I06: actual app-switcher blur, recording/mirroring transitions, PIN shield/clear, lifecycle and cancellation, screenshot limitation | Blocked: no physical iPhone |
| iOS 15–16 | Same tests through legacy path (I07) on physical device | Blocked: no physical iPhone |
| Build warnings | No actionable native warnings; remaining Flutter/Gradle/Xcode compatibility diagnostics must be resolved or explicitly accepted and documented | Open |
| Final packages | Confirm supported SDK/API claims match verified scope; stable candidate tests and zero-warning publish dry runs | Open |

Follow [physical-device verification checklist](physical_device_verification.md). Use only dedicated hardware and dummy PINs, record exact source commit, device/OS and build mode, and attach sanitized outcomes. If an OS/hardware route cannot be tested, keep its verification status blocked and explicitly document the scope. The declared build compatibility ranges are not a statement that physical security is verified. A green simulator build does not waive a hardware security gate. Don't claim production readiness for any unverified platform.

## 3. Stable release sequence and continuing verification

1. Review beta feedback and open security/compatibility issues. Fix regressions with tests; retain threat-model limitations including iOS screenshots, reactive detection, cameras, host security and completed PIN handling.
2. Confirm maintainer-approved supported SDK/platform ranges and remaining third-party warning decisions. Optionally prepare a release candidate `1.0.0-rc.1` for final testing before stable.
3. Align `pubspec.yaml`, `android/build.gradle.kts`, `ios/secure_scramble_keypad.podspec`, example dependency lockfiles and CocoaPods checksum. Preserve the independent example app version and beta changelog history. Add a new `1.0.0` heading; review README installation/status only after evidence is available (do not claim a hosted release before publication).
4. Rerun format/analyze, complete package/example/minimum-SDK suites, native consumer/example builds plus four Simulator lifecycle tests, pana, package archive review and zero-warning dry runs on both supported development SDKs. Complete the physical acceptance follow-up separately.
5. Maintainer approved stable API publication; keep version unpublished until the final automated checks pass. Publish from clean root checkout using the maintainer's own authenticated pub.dev account, then verify the live package, release tag/release notes and public installation example. Never store credentials in the repository.
6. Announce the release with verified platform scope, link to security limitations, and monitor feedback. Do not label beta or Simulator evidence as physical device certification.

The exact candidate at `9b1fe01` has passed final automated checks. Publication is blocked by the sandbox-protected credential file; the maintainer can upload from that checkout using `flutter pub publish`. Confirm the registry before tagging or creating release notes. Hardware follow-up remains separate.
