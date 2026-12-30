# Physical-device verification

Target: reproducible evidence for the native security acceptance gate. A green build, a simulated Dart event, or a Simulator test is not physical-device evidence. Run with dummy data only; the example uses demo PIN `123456` and sends no payments.

## Setup

1. Check out the exact candidate commit and record `git rev-parse HEAD`, Flutter version, device model, OS/build, API level (Android), and app build mode.
2. Use a dedicated Android test phone (Galaxy A16 5G is suitable). Enable Developer options and USB debugging, connect by USB, and accept the trust prompt. Check:
   ```sh
   adb devices
   adb shell getprop ro.build.version.release
   adb shell getprop ro.build.version.sdk
   flutter devices
   ```
3. From the repository, run the bundled demo. Repeat security-critical cases in a release build on the same hardware.
   ```sh
   cd example
   flutter pub get
   flutter run -d <device-id>
   # For the release-mode pass:
   flutter run --release -d <device-id>
   ```
4. For Android, capture sanitized lifecycle logs with `adb logcat -s SecureScrambleKeypad`. For iOS, connect a physical iPhone to Xcode, enable Developer Mode if needed, select your own signing team for Runner, trust the device, and use `flutter devices` and the same run commands with the iPhone ID. Do not change the committed signing settings for a personal device. Device or signing unavailable: mark **Blocked**, not passed.

Test the PIN login and transaction approval examples separately. To test recording state without a secure window, open **Capture diagnostics**; it provides **Start listening**, **Query capture**, and **Stop listening** without enabling window protection. Check the Android API level first: the screen recording visibility callback is only supported on API 35+.

Record the monitoring state, reading source and timestamp. Confirm that the screen starts with an unknown reading. After stopping, check that the previous value is labeled last observed. Restart and wait for a new live event before recording the next result.

## Android physical device

| ID | Scenario / steps | Expected result |
|---|---|---|
| A01 | On unprotected demo home, take a screenshot. Open PIN login, enter two dummy digits, try a hardware screenshot. Repeat with approval sheet. | Home screenshot works; protected window is blocked or the captured image contains no protected pixels. |
| A02 | Start an OS screen recording that includes the app; navigate from home into PIN login and approval sheet, then out. Review the saved clip. Repeat with recording started while the keypad is mounted, if supported. | Protected window content is not visible in the recording; unprotected home can be recorded. Record any transition leakage. |
| A03 | On API 35+, open Capture diagnostics, Query capture and Start listening while idle. Start a real OS MediaProjection recording that includes the diagnostics screen, return to the app, query, then stop recording and query again. Repeat with recording already active before Start listening. | Initial query/stream reflect visibility (normally false when idle); true while the app is visible in the recording; false after stopping. No duplicate consecutive events without state changes. |
| A04 | On API 35+, Stop listening, start/stop recording, then Start listening again while a recording is active. Query before and after. | No stream events after cancellation; a new subscription emits current visibility. Query independently returns current visibility. No crash or stale events. |
| A05 | With recording active open the protected keypad. Try entering digits when the platform reports capture. Stop recording. | If the OS reports visible capture, the shield replaces keys, partial PIN clears and input locks until capture ends. A secure window may be invisible to the recording, so false visibility does not by itself imply failure or prove the shield; separately inspect the recorded pixels and diagnostics. |
| A06 | Enter a partial PIN, press Home, reopen from Recents; repeat for approval. | Default background policy clears partial PIN. Keypad is usable with a fresh entry. |
| A07 | Close the PIN screen and approval sheet; take a screenshot of home, then reopen the keypad and try again. Repeat several times. | Protection is released after the last protected keypad is disposed, and reapplied on reopening. No stuck secure flag, crash or residual PIN. |
| A08 | Test the host's existing `FLAG_SECURE` using the temporary fixture below. | Host flag remains set before mounting and after disposing the plugin; screenshots still blocked on home. |
| A09 | Exercise actual Activity config-change detach/reattach using the temporary fixture below; rotate while protected, test screenshot and open/close the keypad. Also exercise destruction/recreation (e.g. Don't keep activities on the test phone). | Protection and callbacks reattach correctly, no stale Activity callbacks, no crash, no unexpected screenshot exposure; confirm lifecycle callbacks occurred, not just UI rotation. |
| A10 | On an API 24–34 physical device, repeat A01/A02/A07. On an API 35+ test fixture with recording permission intentionally removed, repeat A01/A07 and query. | Window protection remains functional; no recording callbacks are promised below API 35 or with permission removed. Query safely returns false. |
| A11 | Temporary reference-count fixture: enable native protection twice, disable once, then disable again. Verify each stage with a screenshot; repeat with the host flag present. | Remains protected after first disable; clears after final disable only when host did not own protection. |
| A12 | In a test host on API 31+, compare the host overlay policy off and on using a trusted non-system overlay with dummy content. Check PIN entry, nested routes, Activity recreation and return to the previous screen. Repeat with an already enabled host policy and with supported assistive tools. On API 24–30 check that the host skips the API 31 call. | Record overlay visibility separately from screenshot results. With suppression enabled, the test overlay stays hidden on the protected window. After the last protected route closes, the prior policy remains in effect. Verify intended focus, activation and navigation with assistive tools in each mode. |
| A13 | Run the expanded native fixture: two plugin instances share an Activity window; exercise both release orders, nested calls, both initial flag states, engine/Activity detach and config-change reattachment. Also attach to a second real Activity window. | Protection persists until the last owner leaves; final ordinary release restores the host flag; windows remain independent. Record native status and sampled central screenshot checks separately. |

**Recording note:** not all Samsung models expose a built-in recorder. If the test device cannot start a legitimate MediaProjection recording that includes this app, mark A02–A05 as Blocked and use a suitable test device/recorder later. ADB screenrecord alone is not a substitute for verifying the API 35 recording-visibility callback. Never use real banking screens or PINs.

### Temporary Android fixtures (not release changes)

For A08, on a disposable local test branch only, modify `example/android/app/src/main/kotlin/dev/pschkllr/secure_scramble_keypad_example/MainActivity.kt` so the host owns the secure flag before mounting any keypad:

```kotlin
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
}
```

Keep the existing package declaration. Confirm the flag using a screenshot on the demo home page **before** mounting, then **after** disposing the keypad. Revert the fixture afterward; do not ship it as default behavior.

For A09, the normal Flutter example manifest consumes orientation changes via `android:configChanges`. To verify actual configuration-change detachment, temporarily remove orientation and screen-size entries from the example Activity's configChanges (in the disposable branch); add debug-only lifecycle logging at the plugin's `onDetachedFromActivityForConfigChanges`, `onReattachedToActivityForConfigChanges`, `onDetachedFromActivity` and `onAttachedToActivity`. Do not log PINs. Rotate or otherwise force the relevant lifecycle event and confirm the callbacks occurred. If the engine is recreated instead, record that separately. Restore the manifest and logging afterward. Turn off Don't keep activities after testing.

For A10, use a temporary manifest overlay removing the plugin's permission only in the test build. For A11, create test-only buttons that call `SecureScrambleKeypadPlatform.instance.enableScreenProtection()` and `disableScreenProtection()` separately; await each call, then take the screenshot. Ensure every successful enable is balanced with a disable, and revert the fixture. If no fixture is used, these cases remain pending.

## iOS physical device

An iOS Simulator pass is not a substitute for these tests. Use a borrowed or dedicated physical iPhone; if you only have Android hardware, mark these cases Blocked until a physical iOS device is available.

| ID | Scenario / steps | Expected result |
|---|---|---|
| I01 | Open PIN login, enter two demo digits, open the real app switcher. Repeat with approval sheet. | Preview obscures protected window contents (including nearby transaction details), with no readable PIN keypad or sensitive content. Repeat several times. |
| I02 | Return to the app; close/reopen keypad and switch apps again. | Blur removed on activation, no stuck overlay, partial PIN cleared after background, and subsequent protection works. |
| I03 | In Capture diagnostics on a real iPhone, query/start listening idle, then start Control Center screen recording, return to app, query, stop, return and query. Repeat by starting recording before subscribing. | Query and stream reflect the real capture state; initial and transition events match the OS. |
| I04 | Start recording or supported mirroring before opening the protected keypad. Try the keypad, stop capture, return; repeat by starting capture after entering partial PIN. | When active capture is detected the keypad shields, partial PIN clears, input locks, and entry works again after capture ends. Record any delay or exposed frames (reactive detection cannot guarantee zero exposure). |
| I05 | Stop diagnostics subscription, toggle recording/mirroring, then resubscribe while active. | No new events after cancellation; fresh initial state on resubscription; no stale callbacks. |
| I06 | Take a normal screenshot while using the keypad, using only dummy data. | iOS screenshots are not blocked by the plugin. Document this expected limitation; never claim screenshot prevention. |
| I07 | Repeat I01–I05 on both an iOS 15–16 device (legacy path) and iOS 17+ device (scene-trait path). | Behavior matches the relevant API path. If one OS range cannot be tested, mark that range Blocked. |
| I08 | On a physical iPad with multi-window support, use a test host with two scenes and separate Flutter engines. The bundled example is single-scene. Protect one window, switch focus, compare each app-switcher preview and repeat I03–I05. Move the Flutter view, release its engine and repeat with the windows reversed. | Only the protected host blurs. Capture reads and events follow its scene or the shared screen on the legacy path. The previous window has no leftover blur or callbacks. Record each OS and build mode separately. |

## Evidence and acceptance

### Maintainer report — 2026-12-19

On December 19, 2026 the maintainer reported that normal Android physical-device example testing worked as expected on a Samsung Galaxy A16 5G (SM-A166P), Android 16 / API 36. Read-only ADB device properties corroborated the model and OS/API, and the local checkout was `7681071` (same package sources as `f9a3835`). The maintainer confirmed only normal example tests were performed; per-case logs, exact tested build mode, recording-positive shield transition, and native fixture cases were not independently verified. Record A01–A07 as a maintainer-reported normal-example group result, not a certification of each condition. A08 host `FLAG_SECURE` preservation, A09 actual Activity config-change detach/reattach, A10 older Android and permission-removed paths, A11 reference counting, and all iOS physical cases remain open. The stable physical-device acceptance gate is unmet.

The group report below does not establish separate per-case pass evidence, build mode, or recordings; record those in a later detailed test session.

### API 36 native fixture — 2026-12-19

On December 19, 2026, with the maintainer's approval, ran two disposable native fixture APKs on the physical Galaxy A16 5G (SM-A166P, Android 16/API 36). Used the release-compiled plugin classes from the maintainer's local `7681071` checkout and matching Flutter embedding/Kotlin runtime; no production source or normal installed example was modified. Both APKs were uninstalled afterward. All 22 native assertions and 10 sampled ADB screen-capture checks passed. A08 host-owned `FLAG_SECURE` stayed set after releases; A11 double-enable/first-disable retained protection and final disable cleared it when not host-owned. A09 real Android `Activity.recreate()` confirmed old/new Activity identity, `isChangingConfigurations=true`, manually dispatched ActivityAware detach/reattach, rebound Activity and new recording callback, idle state, cancellation and protection release. Full Flutter engine-driven callback dispatch and live recording during recreation remain unverified. A10 permission-omitted manifest confirmed permission absent, false query/initial stream, no registered callback, protected black sample and restored visible sample after release; API 24–34 and live recording conditions still need testing. Captures sampled the central test-only solid-color region (all visible samples green, all protected samples black); they are not exhaustive video/pixel leakage evidence. Added reproducible test-only harness under `tool/android_physical_fixture/` (excluded from published package) and [sanitized physical evidence](verification/android_api36_2026-12-19.md). The portable wrapper was syntax-checked; the same fixture logic/build/ADB sequence was executed locally. iOS physical hardware is still unavailable.

Reproduce with the [test-only fixture instructions](https://github.com/PSCHKLLR/secure_scramble_keypad/tree/trunk/tool/android_physical_fixture).

- Record each device/OS, exact commit, build mode, date, result (Pass / Fail / Blocked / Not run), and a short observation with sanitized log snippets or photos/video of the dedicated demo. For a blocked screenshot, describe the OS response; a black image can also be evidence if no demo content is visible.
- Record whether screen recording was started via system UI, which app/window was included, and whether the test involved a protected window or the unprotected diagnostics screen.
- If a result fails or shows data exposure, open a reproducible repository issue with dummy data only. Do not attach real secrets. For security-sensitive findings, report privately to the maintainer rather than posting exploit details publicly.
- Do not mark the physical-device gate complete until every required case and OS path is passed or an explicit, documented support-scope decision has been made. Preview release status and the existing Simulator/build evidence do not waive that gate.

| Test ID | Device / OS / API | Build mode | Result | Observation / sanitized evidence |
|---|---|---|---|---|
| A01 | Galaxy A16 5G / Android 16 / API 36 | Not confirmed | Group reported successful | Normal-example group only; no separate case evidence recorded. |
| A02 | Galaxy A16 5G / Android 16 / API 36 | Not confirmed | Group reported successful | Normal-example group only; no separate case evidence recorded. |
| A03 | Galaxy A16 5G / Android 16 / API 36 | Not confirmed | Group reported successful | Normal-example group only; no separate case evidence recorded. |
| A04 | Galaxy A16 5G / Android 16 / API 36 | Not confirmed | Group reported successful | Normal-example group only; no separate case evidence recorded. |
| A05 | Galaxy A16 5G / Android 16 / API 36 | Not confirmed | Group reported successful | Normal-example group only; no separate case evidence recorded; capture-positive branch not isolated. |
| A06 | Galaxy A16 5G / Android 16 / API 36 | Not confirmed | Group reported successful | Normal-example group only; no separate case evidence recorded. |
| A07 | Galaxy A16 5G / Android 16 / API 36 | Not confirmed | Group reported successful | Normal-example group only; no separate case evidence recorded. |
| A08 | Galaxy A16 5G / Android 16 / API 36 | Release-compiled native plugin fixture | Pass | Host preexisting flag preserved after both releases; sampled capture black. |
| A09 | Galaxy A16 5G / Android 16 / API 36 | Release-compiled native plugin fixture | Partial pass | Actual Activity recreation with manually dispatched plugin lifecycle methods; flag, new callback and release checks passed. Full Flutter engine dispatch/live recording remains open. |
| A10 | Galaxy A16 5G / Android 16 / API 36 | Release-compiled native plugin fixture | Partial pass | Permission-omitted idle query/stream/callback and screenshot protection/release passed; API 24–34 and active capture still open. |
| A11 | Galaxy A16 5G / Android 16 / API 36 | Release-compiled native plugin fixture | Pass | Double enable, first disable, last disable and host-owned flag checks passed; sampled captures black/visible as expected. |
| A12 | | | Not run | Requires a host that opts into overlay controls and a physical device. |
| A13 | | | Not run | New shared-window fixture and two additional sampled screenshots. |
| I01 | | | Not run | |
| I02 | | | Not run | |
| I03 | | | Not run | |
| I04 | | | Not run | |
| I05 | | | Not run | |
| I06 | | | Not run | |
| I07 | | | Not run | |
| I08 | | | Blocked | Physical multi-window host unavailable. Simulator tests use scene doubles. |

### API 37 physical release-mode evidence — 2026-12-26

A dedicated Galaxy A16 5G (SM-A166P), Android 17/API 37, exercised the release demo and test-only fixtures at source commit `1135b4a124acaacbbb1054d41a507ee912bf9771`. See [sanitized API 37 evidence](verification/android_api37_2026-12-26.md) for exact build hashes, case-by-case observations, real app-only MediaProjection callback/cancellation results, and actual Flutter embedding dispatch with a retained engine. All 25 native fixture assertions and 10 sampled screenshot checks passed. The API 36 rows above remain historical; this matrix does not qualify later source commits.

| Test ID | Device / OS / API | Build mode | Result | Observation / sanitized evidence |
|---|---|---|---|---|
| A01 | Galaxy A16 5G / Android 17 / API 37 | Release demo | Pass (sampled ADB) | Home visible; both protected routes black after dummy entry; screenshot gesture not exercised. |
| A02 | Galaxy A16 5G / Android 17 / API 37 | Release demo | Partial pass | Real single-app projection samples black on protected routes, home visible; full recording/transition review and mounted-start pending. |
| A03 | Galaxy A16 5G / Android 17 / API 37 | Release demo | Pass | Real capture query/stream false → true → false; new active subscription true. |
| A04 | Galaxy A16 5G / Android 17 / API 37 | Release demo | Pass | Cancellation suppressed start/stop events; independent query and active resubscription passed. |
| A05 | Galaxy A16 5G / Android 17 / API 37 | Release demo | Partial pass | Visible capture shield and inaccessible keys on both routes; isolated partial clearing and same-route recovery pending. |
| A06 | Galaxy A16 5G / Android 17 / API 37 | Release demo | Pass | Same-process background/resume cleared dummy partial PIN; fresh entry accepted. |
| A07 | Galaxy A16 5G / Android 17 / API 37 | Release demo | Pass (sampled ADB) | Repeated dispose/reopen restored visible home and protected black route. |
| A08 | Galaxy A16 5G / Android 17 / API 37 | Release-compiled native fixture | Pass | Host-owned flag preserved after releases. |
| A09 | Galaxy A16 5G / Android 17 / API 37 | Native + retained-engine release fixtures | Pass (idle capture scope) | Actual Flutter config-change and ordinary detach/reattach callbacks; same engine reused, flag/callback restored. Active capture during recreation pending. |
| A10 | Galaxy A16 5G / Android 17 / API 37 | Release-compiled native fixture | Partial pass | Permission absent, false query/stream, no callback, windowOnly status, screenshot protection/release; API 24–34 and active permission-omitted capture pending. |
| A11 | Galaxy A16 5G / Android 17 / API 37 | Release-compiled native fixture | Pass | Reference count and host flag behavior passed. |

The physical acceptance gate remains unmet. Re-run affected paths on the final candidate (later trunk commits change key widgets and capture diagnostics). No iOS physical or A12 evidence was collected in this session.

### iOS 26.6 physical release-mode evidence — 2026-12-29

On a physical iPhone 11, tested the held v1.2.0 preparation commit `7d3ca57582cce0579f8320e2c4cb55b9d7bad048` with an isolated, release-mode login/approval fixture. See [case-by-case iOS evidence](verification/ios26_6_2026-12-29.md) for the 53 successful assertions across the initial and focused retry, real Control Center recording events, native full-window blur observations, owner preview/screenshot confirmation and test-driver timeout. I01–I03 and I05 passed in the observed single-scene/recording scope. I04 passed observed recording shield, clear, lock and recovery checks but mirroring and frame leakage remain unverified. I06 confirmed iOS's expected screenshot limitation. I07 modern scene-host scope is partial; the legacy iOS 15–16 path remains blocked. I08 remains blocked on a real multi-window iPad. No physical acceptance gate promotion, support-scope change or release authorization follows from this run. Requalify affected paths on the final candidate.
