# Disposable native Android physical fixture

Tests the actual release-compiled plugin's native methods on a dedicated Android API 35+ phone. It does **not** run a FlutterEngine or pretend to verify Flutter embedding dispatch: a genuine Activity recreation manually drives the ActivityAware callbacks. It does not start recording itself or test API 24–34. An optional user-consented single-app projection tests the permission-omitted path while capture is active.

## Prerequisites

- Dedicated unlocked test phone (USB/wireless ADB), Android API 35+. Leave the developer option Don't keep activities off so the independent-window test can retain both real Activity instances.
- SDK platform 36 and build tools 36.0.0, JDK 17, Python 3, local Flutter/Gradle caches from a release build.
- From the exact source checkout, rebuild the example before using the fixture: `cd example && flutter build apk --release`. This supplies the release-compiled plugin jar; do not use a stale build.
- Set `ANDROID_HOME`, `JAVA_HOME`, `FLUTTER_ROOT` and `ANDROID_SERIAL` (select with `adb devices`). Optional `GRADLE_USER_HOME`, `KOTLIN_VERSION`, and `BUILD_TOOLS_VERSION` overrides.

From repo root:

```bash
bash tool/android_physical_fixture/run.sh
```

The script refuses to overwrite existing disposable package IDs, builds two temporary signed native APKs (with and without the recording permission), installs them on the specified phone, opens only its test-only green screen, and checks window flags, lifecycle/callback state and sampled central screenshot pixels. No actual PINs or personal screens should be displayed. Captures are discarded rather than retained. Both fixture apps are uninstalled in cleanup; the regular example application is not touched. If ADB disconnects or cleanup fails, remove only the explicitly named disposable apps, `dev.pschkllr.keypadfixture` and `dev.pschkllr.keypadfixture.nopermission`. Do not ignore failures or run this on a personal phone containing sensitive data.

The expanded suite expects 58 native assertions and 12 sampled screenshot checks. A13 adds 23 assertions for two plugin instances on the same window, nested requests, both release orders, both initial host flag states, engine/Activity detachment, configuration reattachment, and independent real Activity windows. Two new central pixel samples verify the remaining owner stays protected and the final release restores visibility. A13 requires fresh physical execution; prior results below do not qualify it.

The hosted Android emulator runs A13 with the already debug-compiled example and `SSK_SHARED_WINDOW_ONLY=1`. It checks 23 native assertions against real Android windows, without screenshot or physical-device claims. The two instances use manually dispatched plugin lifecycle callbacks, not actual engine dispatch.

The preceding fixture expected 35 native assertions and 10 sampled screenshot checks. Ten #37 regression assertions cover repeated query, monitoring status, callback absence, cancellation/resubscription and ordinary detach/reattach on the permission-omitted fixture. The expanded assertions require a new physical run. Three status assertions cover pending protection during Activity recreation, restored protection and window protection without recording permission. All 25 assertions and 10 sampled screenshots passed on Galaxy A16 API 37 on 2026-12-26 using source commit `1135b4a124acaacbbb1054d41a507ee912bf9771`; see the [sanitized API 37 evidence](../../doc/verification/android_api37_2026-12-26.md). This does not qualify later source commits. A08 and A11 are supported by this test within its fixture scope; A09 and A10 remain partially verified for the reasons above. The earlier 22-assertion version was exercised on a Galaxy A16 API 36 on 2026-12-19; the consolidated portable wrapper was statically checked afterward. Rebuild/retest on each final release candidate.

To repeat the suite with the permission-omitted fixture actively shared, use `SSK_WAIT_FOR_CAPTURE=1 bash tool/android_physical_fixture/run.sh`. At the prompt, use a legitimate OS MediaProjection recorder to share only the temporary fixture task, then return to that app and press Enter. Never select the entire screen or another app. The script checks the selected task before and after the permission-omitted stages, refuses unverified projection, and samples only the fixture's green screen. Stop sharing when finished (uninstall cleanup also removes the target). This is not a full video-transition test.
