# Automated release checklist

Use this procedure for future releases. The version-specific sections below
are historical records, including their manual publication order.

## One-time setup

1. Promote the workflow from `trunk` to `main` through a reviewed PR. Protect
   `main`, restrict creation of `v*` tags to release maintainers and block tag
   updates and deletion. Allow GitHub Actions to create releases.
2. Create the GitHub environment `pub.dev`, restrict it to release tags and
   require a maintainer to review deployments. Review the tagged workflow and
   commit before approving. A tag selects the workflow code that runs.
3. Confirm [the registered package](https://pub.dev/packages/secure_scramble_keypad)
   and uploader access. In the package's Admin tab, configure
   [automated publishing](https://dart.dev/tools/pub/automated-publishing)
   from `PSCHKLLR/secure_scramble_keypad` with tag pattern `v{{version}}`.
   Require the GitHub environment `pub.dev`. Only the publish job requests
   OIDC credentials. Only the final job can write GitHub Releases.
   Do not store a pub token or a personal access token.

## Prepare and validate

- [ ] Choose a stable or prerelease version such as `1.2.0-rc.1`. Align
      pubspec, Android version, podspec, canonical example lockfile and CocoaPods
      checksum. Keep the example's own version. Add one nonempty changelog
      section headed `## <version>` and review the upgrade notes.
- [ ] Record physical verification and any explicit exceptions for this
      candidate. Earlier approvals do not transfer. Complete review and
      promote the approved tree from `trunk` to `main`.
- [ ] In Actions run **Validate and publish keypad** manually on the candidate.
      This runs the five existing CI workflows and preflight without publication.
      A release-workflow PR runs preflight alongside the usual PR checks.
      Inspect the exact commit's analysis, tests, coverage, minimum SDK,
      native builds, integrations, quality score, lock enforcement and package
      selection. Resolve warnings before tagging.

For a local preflight use a clean checkout with Flutter 3.47.9 and Python 3.9+.
The helper checks the verbose Pub file listing against tracked package files
and fails closed if the canonical output format changes.

```sh
(cd example && flutter pub get --enforce-lockfile)
flutter pub get
python3 -B -m unittest discover -s .github/scripts -v
python3 -B .github/scripts/release.py preflight
git status --short
```

## Authorize a release

Only after explicit release approval, set `VERSION` and `APPROVED_SHA` to the
reviewed version and full production commit. The following push starts a live
release. A tag must be new, match the version exactly and point into `main`.

```sh
git fetch origin main --tags
git merge-base --is-ancestor "$APPROVED_SHA" origin/main &&
  git tag -a "v$VERSION" "$APPROVED_SHA" -m "v$VERSION" &&
  git push origin "refs/tags/v$VERSION"
```

- [ ] Check the tag run and approve the protected deployment. The workflow
      repeats preflight, skips an existing pub.dev version, polls the exact
      version up to 12 times, compares its archive checksum and file contents,
      and installs the exact version in a fresh Flutter consumer.
- [ ] Verify the GitHub Release notes, registry link and both assets. The
      workflow downloads both assets from the draft and verifies their bytes
      before publication. Prereleases stay out of Latest. After downloading
      both assets, run `shasum -a 256 -c secure_scramble_keypad-$VERSION.tar.gz.sha256`.
      Record the release links and update public documentation.

## Recovery

Use **Re-run failed jobs** on the original tag run. Manual dispatch validates
only. Runs for one ref are serialized. Do not move a tag or manually upload
the package during recovery.

- Before publication, resolve transient failures and retry the same run. If
  source changes are needed, prepare a new reviewed version and tag.
- After a timeout, check the exact pub.dev version before retrying. If publication
  may have succeeded, wait for the registry to settle. The publish step checks
  for an existing version. Verification and release jobs never publish to pub.dev.
  To check a published tag locally, check out its clean commit and run
  `python3 -B .github/scripts/release.py verify`.
- A matching draft resumes with missing files only. An existing public release
  is checked without edits. A checksum, content, notes or asset conflict stops
  the run. Keep the draft private and investigate the discrepancy with the
  maintainer. Never overwrite an asset. A bad published package requires a
  separately approved corrective version.

# v1.2.0 release checklist — candidate preparation

**Status:** preparation only. The maintainer requested on 2026-12-27 to hold publication for a few days after the v1.1.0 release. Do not create or push `v1.2.0`, publish to pub.dev, or create a GitHub Release until renewed explicit approval. Keep production on v1.1.0.

- [x] Scope reviewed: #25, #27, #16, #24, #4 implemented and merged to trunk; #6 release workflow implemented in #47, but live OIDC setup and first publication/asset verification remain pending. #20 and #2 are separate follow-ups.
- [x] Prepare 1.2.0 changelog, Dart/Android/iOS metadata, example dependency lock and CocoaPods checksum, README and public guides; preserve independent example version and platform floors.
- [x] Local canonical Flutter 3.47.9 / Dart 3.13.7 checks on the earlier preparation tree: 236 package tests, 36 example tests and 9 release-helper tests passed; format, analysis and example lock enforcement passed. Revalidate the updated candidate.
- [ ] Review candidate PR and validate exact candidate using both development SDKs, minimum SDK, native compatibility, native integrations, package quality and release preflight (manual validation only; no tag).
- [x] Incorporate [PR #57](https://github.com/PSCHKLLR/secure_scramble_keypad/pull/57) (merged on trunk at `bdf65254a1e52086d73c871ddfc68cea11812202`): [physical iPhone 11 evidence](verification/ios26_6_2026-12-29.md) at tested candidate `7d3ca57582cce0579f8320e2c4cb55b9d7bad048`. 53 successful assertions across two release-mode attempts; I01–I03/I05 observed single-scene recording scope passed, I04 recording shield/lock/clear/recovery passed, I06 screenshot limitation confirmed. Original timeout retained; focused retry completed. Evidence applies to that runtime tree, not a new frozen candidate.
- [ ] Complete remaining iOS physical scope (#11/#13): mirroring and recorded-frame/transition review, I07 legacy iOS 15–16 and I08 simultaneous-scene/multi-engine iPad cases, or obtain a separately approved release-specific exception. Requalify affected paths if final runtime changes.
- [ ] Record exact-candidate Android affected-path and accessibility verification; previous v1.1.0 results remain historical. Older Android physical scope also requires a release-specific decision; retain supported SDK floors.
- [x] Incorporate privacy fixes [#58](https://github.com/PSCHKLLR/secure_scramble_keypad/pull/58) (#56) and [#59](https://github.com/PSCHKLLR/secure_scramble_keypad/pull/59) (#55) from trunk `b25db6b2ef0d930f72798d716e7e8e4ac27054b9`. Both exact PR heads passed all 25 applicable hosted jobs; #56 passed 25 focused/widget, 243 package and 36 example tests; #55 passed the 23-assertion A13 Android API 35 emulator fixture and four Flutter integrations. #56 is closed for automated acceptance; #55 remains open for physical acceptance.
- [ ] Verify both fixes on the combined v1.2.0 candidate. Run Android A13 on the A16 (58 native assertions and 12 sampled screenshot checks in the expanded full fixture), affected recording/embedding and accessibility paths, and retest iOS controller/opt-out capture transitions. Keep prior iPhone evidence scoped to the old runtime.
- [ ] Verify pending #6 one-time configuration: protected `pub.dev` environment, tag protection and authorized pub.dev OIDC setup. Do not change publication settings without maintainer direction.
- [ ] Recheck the approved candidate, release timing, CI and hardware gates before promoting to main and obtaining separate release approval.
- [ ] Only after approval: create new matching tag, verify tag workflow, pub.dev archive, fresh consumer and GitHub Release assets; reconcile trunk and record evidence, then update portfolio separately.

---

# v1.1.0 release checklist

**Status (2026-12-27):** v1.1.0 was published at 12:22 MYT within maintainer-approved scope; [pub.dev](https://pub.dev/packages/secure_scramble_keypad/versions/1.1.0) and [GitHub release](https://github.com/PSCHKLLR/secure_scramble_keypad/releases/tag/v1.1.0) verified. Production commit/tag `adedae71aea33149650e5e2cb228f11ddad86fee`. This minor release includes additive native status/recovery APIs and key styling. Review the documented mobile missing-plugin behavior change against the supported API contract before release; do not silently backport this scope as a patch. No physical-device evidence establishes security certification.

## 1. Scope and issue completion

- [x] Sync released main history into trunk ([#38](https://github.com/PSCHKLLR/secure_scramble_keypad/pull/38), both Flutter SDK checks passed; no tree changes).
- [x] Implementation merged into trunk: #9 accessible protection recovery, #10 explicit mobile protection status, #11 host-scoped iOS privacy (physical acceptance still open), #14 example capture diagnostics, #15 integration CI, #22 short-viewport scrolling and #23 optional contrasting key foreground.
- [x] Implement #37 and reproduce red/green with the native regression model; physically retest the exact fix on API 37 ([PR #39 retest](https://github.com/PSCHKLLR/secure_scramble_keypad/pull/39#issuecomment-8096574139)).
- [x] #39 merged into trunk (`f623550`) and #37 closed. Physical retest passed on exact PR head `3c81b03`, verified as a trunk ancestor. The 3.50.0 iOS integration subsequently passed; all applicable #39 hosted checks passed.
- [x] #12 closed: [final A16 API 37 candidate retest](https://github.com/PSCHKLLR/secure_scramble_keypad/pull/43#issuecomment-8102347999), 35 native assertions and 32 sampled screenshot checks; normal and permission-omitted active sharing, query/listener and release/recovery verified. Older API 24–34 physical testing deferred for this release, not a reduction in SDK support. A12 overlay independent.
- [x] #26 resolved and closed: [PR #41](https://github.com/PSCHKLLR/secure_scramble_keypad/pull/41) merged (`a0f7506`), both SDK lanes, canonical enforcement/drift checks, quality and native examples passed.
- [x] **Maintainer-approved iOS hardware scope exception for v1.1.0 only (2026-12-27 04:20 MYT):** defer physical live recording/mirroring, app-switcher blur, simultaneous scenes and iOS 15–16 legacy capture ([#11](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/11), [#13](https://github.com/PSCHKLLR/secure_scramble_keypad/issues/13) remain open). Simulator/native CI is not physical acceptance. Retain declared iOS 15+ support; disclose unverified target-device behavior, reactive capture and inability to block screenshots. No security certification; no automatic waiver for later releases.
- [x] Confirm release scope and defer #2, #4, #6, #16, #20, #24, #25, #27 to later work unless a new release blocker is established.

## 2. Prepare the release candidate

- [x] Prepare 1.1.0 changelog, including #22, #23, #37, #14/#15 and #26.
- [x] Align package, Android, podspec and example lock metadata to 1.1.0; preserve the independent example version. Verify canonical lock resolution in candidate CI.
- [x] Reviewed public API and matching native rebuild requirements for `ScreenProtectionStatus`, `getScreenProtectionStatus()`, `protectionErrorBuilder`, `keyForegroundColor` and explicit missing mobile registration errors.
- [x] Update README/public integration docs for 1.1.0; preserve SDK floors and physical evidence limits. Hosted dependency instructions conditional on registry availability.
- [x] Verified exact candidate `739288d7874dc8584ccee0c6c440f5f0dd0780b9` (tree `3a38decdea1febaf161b25ae0720339a958e19ad`), merged in [#43](https://github.com/PSCHKLLR/secure_scramble_keypad/pull/43) at `8fa36c5` with identical tree. Local clean dry run 108 KB, zero warnings; archive listing inspected, maintainer-only fixture/checklist and generated binaries excluded. This checklist-only follow-up is excluded by `.pubignore`; verify published archive matches reviewed content.

## 3. Candidate verification

| Gate | Current evidence | Final candidate requirement |
|---|---|---|
| Flutter format, analyze, package/example suites | [Candidate Flutter CI](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/51978049721): both development SDK lanes passed; canonical 3.47.9 enforcement and no drift passed; both publish dry runs passed | Passed |
| Minimum SDK / native compatibility | [3.27 consumer](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/51978049771), [native SDK matrix](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/51978049773): all five native lanes passed including SwiftPM on retry | Passed |
| Native example / integration tests | [Candidate native examples](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/51978049699): all four jobs passed; 3.50 Android and iOS integration executed and passed | Passed |
| Android A01–A11 | [Candidate affected-path physical retest](https://github.com/PSCHKLLR/secure_scramble_keypad/pull/43#issuecomment-8102347999) passed normal/omitted permission and native fixture (35 assertions, 32 screenshot samples); prior retained-engine actual embedding evidence remains separate | Passed API 37 scoped acceptance; API 24–34 physical deferred, A12 independent |
| iOS physical I01–I08 | #11/#13 remain open; Simulator/native CI passed; physical tests not run | Deferred for v1.1.0 only by explicit maintainer approval |
| Package quality and archive | [Candidate package quality](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/51978049727) passed; both SDK dry runs passed; clean Mac archive listing 108 KB, 0 warnings | Passed; verify registry archive after publication |

- [x] All five hosted workflows passed on exact candidate; final SwiftPM rerun passed. Pre-setup cancellations were not counted as passes.
- [x] Reviewed and recorded release-specific physical scope limits; public README/docs retain warnings. No prior release exception or physical test result automatically qualifies future releases.

## 4. Publish and verify

- [x] [#45](https://github.com/PSCHKLLR/secure_scramble_keypad/pull/45) promotion merged with maintainer approval; exact tree equality verified. All five promotion and main workflows passed, including final [iOS integration retry](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/52005406075) and [native SDK matrix](https://github.com/PSCHKLLR/secure_scramble_keypad/actions/runs/52005406126). Previous cancellations and timeouts were not counted.
- [x] Published from clean verified main with authenticated Dart CLI after canonical lock enforcement, zero drift, and 108 KB / zero-warning dry run. Registry recorded `2026-12-27T04:22:41.569372Z`.
- [x] [Registry version 1.1.0](https://pub.dev/packages/secure_scramble_keypad/versions/1.1.0) verified. Fresh hosted consumer resolved exact 1.1.0; lock checksum matched. All 106 archive files matched the tagged commit byte-for-byte. [Official archive](https://pub.dev/api/archives/secure_scramble_keypad-1.1.0.tar.gz) SHA-256: `2481d80a76097f3baee414755ba724ced54f93ebcf130d3419bc489c6d5e66e2`.
- [x] [GitHub Release v1.1.0](https://github.com/PSCHKLLR/secure_scramble_keypad/releases/tag/v1.1.0) published with release notes, official registry archive link and checksum; tag verified at exact production commit.
- [x] Recreated `trunk` at the exact published main commit after promotion removed the source branch; verified both refs identical before this archive-excluded documentation follow-up.
- [ ] Update portfolio documentation and prepare an announcement separately; publication of an announcement requires maintainer direction.

---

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
