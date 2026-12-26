# Disposable native Android physical fixture

Tests the actual release-compiled plugin's native methods on a dedicated Android API 35+ phone. It does **not** run a FlutterEngine or pretend to verify Flutter embedding dispatch: a genuine Activity recreation manually drives the ActivityAware callbacks. It also does not trigger actual screen recording or test API 24–34.

## Prerequisites

- Dedicated unlocked test phone (USB/wireless ADB), Android API 35+.
- SDK platform 36 and build tools 36.0.0, JDK 17, Python 3, local Flutter/Gradle caches from a release build.
- From the exact source checkout, rebuild the example before using the fixture: `cd example && flutter build apk --release`. This supplies the release-compiled plugin jar; do not use a stale build.
- Set `ANDROID_HOME`, `JAVA_HOME`, `FLUTTER_ROOT` and `ANDROID_SERIAL` (select with `adb devices`). Optional `GRADLE_USER_HOME`, `KOTLIN_VERSION`, and `BUILD_TOOLS_VERSION` overrides.

From repo root:

```bash
bash tool/android_physical_fixture/run.sh
```

The script refuses to overwrite existing disposable package IDs, builds two temporary signed native APKs (with and without the recording permission), installs them on the specified phone, opens only its test-only green screen, and checks window flags, lifecycle/callback state and sampled central screenshot pixels. No actual PINs or personal screens should be displayed. Captures are discarded rather than retained. Both fixture apps are uninstalled in cleanup; the regular example application is not touched. If ADB disconnects or cleanup fails, remove only the explicitly named disposable apps, `dev.pschkllr.keypadfixture` and `dev.pschkllr.keypadfixture.nopermission`. Do not ignore failures or run this on a personal phone containing sensitive data.

Expect 25 native assertions and 10 sampled screenshot checks. Three status assertions cover pending protection during Activity recreation, restored protection and window protection without recording permission. All 25 assertions and 10 sampled screenshots passed on Galaxy A16 API 37 on 2026-12-26 using source commit `1135b4a124acaacbbb1054d41a507ee912bf9771`; see the [sanitized API 37 evidence](../../doc/verification/android_api37_2026-12-26.md). This does not qualify later source commits. A08 and A11 are supported by this test within its fixture scope; A09 and A10 remain partially verified for the reasons above. The earlier 22-assertion version was exercised on a Galaxy A16 API 36 on 2026-12-19; the consolidated portable wrapper was statically checked afterward. Rebuild/retest on each final release candidate.
