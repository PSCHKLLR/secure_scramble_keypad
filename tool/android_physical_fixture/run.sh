#!/usr/bin/env bash
# Physical Android checks for the release-compiled plugin, isolated from the normal example app.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
: "${ANDROID_SERIAL:?Set ANDROID_SERIAL to the dedicated physical test device}"
: "${JAVA_HOME:?Set JAVA_HOME to JDK 17}"
: "${FLUTTER_ROOT:?Set FLUTTER_ROOT to the Flutter SDK used to build the example}"
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
: "${SDK:?Set ANDROID_HOME or ANDROID_SDK_ROOT}"
BT="$SDK/build-tools/${BUILD_TOOLS_VERSION:-36.0.0}"
ANDROID="$SDK/platforms/android-36/android.jar"
GRADLE_HOME="${GRADLE_USER_HOME:-$HOME/.gradle}"
export PATH="$JAVA_HOME/bin:$PATH"
device() { "$SDK/platform-tools/adb" -s "$ANDROID_SERIAL" "$@"; }
test "$(device get-state)" = device
api="$(device shell getprop ro.build.version.sdk | tr -d '\r')"
if [[ "$api" -lt 35 ]]; then echo "This fixture suite requires Android API 35+ (API 24–34 needs separate tests)"; exit 1; fi
normal=dev.pschkllr.keypadfixture
no_permission="$normal.nopermission"
for p in "$normal" "$no_permission"; do
  if device shell pm path "$p" | grep -q '^package:'; then
    echo "Package $p already exists; refusing to overwrite it"
    exit 1
  fi
done
D="$(mktemp -d)"
normal_installed=false
no_permission_installed=false
cleanup() {
  if $normal_installed; then device uninstall "$normal" >/dev/null || echo "Remove disposable app $normal manually" >&2; fi
  if $no_permission_installed; then device uninstall "$no_permission" >/dev/null || echo "Remove disposable app $no_permission manually" >&2; fi
  rm -rf "$D"
}
trap cleanup EXIT
# The targeted emulator check reuses the already compiled debug plugin. The
# full physical suite deliberately continues to use the release build.
mode=release
taskSuffix=Release
variants=(normal nopermission)
if [[ "${SSK_SHARED_WINDOW_ONLY:-0}" == 1 ]]; then
  mode=debug
  taskSuffix=Debug
  variants=(normal)
fi
PLUG="$ROOT/example/build/secure_scramble_keypad/intermediates/runtime_library_classes_jar/$mode/bundleLibRuntimeToJar$taskSuffix/classes.jar"
if [[ ! -s "$PLUG" ]]; then
  echo "Build the example with flutter build apk --$mode before running this fixture."
  exit 1
fi
ENGINE="$(cat "$FLUTTER_ROOT/bin/cache/engine.stamp")"
EMBED="$(find "$GRADLE_HOME/caches/modules-2/files-2.1/io.flutter/flutter_embedding_$mode/1.0.0-$ENGINE" -name '*.jar' | head -1)"
KOTLIN_VERSION="${KOTLIN_VERSION:-$(sed -nE 's/.*id\("org\.jetbrains\.kotlin\.android"\) version "([^"]+)".*/\1/p' "$ROOT/example/android/settings.gradle.kts")}"
KOTLIN="$(find "$GRADLE_HOME/caches/modules-2/files-2.1/org.jetbrains.kotlin/kotlin-stdlib/$KOTLIN_VERSION" -name '*.jar' | head -1)"
test -s "$EMBED"; test -s "$KOTLIN"
printf 'Source checkout: '; git -C "$ROOT" rev-parse HEAD
printf 'Device model: '; device shell getprop ro.product.model
printf 'Android API: %s\n' "$api"
shasum -a 256 "$PLUG" "$ROOT/android/src/main/kotlin/dev/pschkllr/secure_scramble_keypad/SecureScrambleKeypadPlugin.kt"
mkdir -p "$D/classes" "$D/dex"
"$JAVA_HOME/bin/javac" -source 8 -target 8 -classpath "$ANDROID:$PLUG:$EMBED:$KOTLIN" -d "$D/classes" "$ROOT/tool/android_physical_fixture/FixtureActivity.java" "$ROOT/tool/android_physical_fixture/SharedWindowChecks.java"
"$JAVA_HOME/bin/jar" cf "$D/fixture.jar" -C "$D/classes" .
"$BT/d8" --release --min-api 24 --lib "$ANDROID" --output "$D/dex" "$D/fixture.jar" "$PLUG" "$EMBED" "$KOTLIN" > "$D/d8.log" 2>&1 || { tail -50 "$D/d8.log"; exit 1; }
"$JAVA_HOME/bin/keytool" -genkeypair -keystore "$D/test.keystore" -storepass android -keypass android -alias fixture -keyalg RSA -keysize 2048 -dname 'CN=Disposable Test Fixture' -validity 2 >/dev/null 2>&1
for variant in "${variants[@]}"; do
  app="$normal"
  perm='<uses-permission android:name="android.permission.DETECT_SCREEN_RECORDING"/>'
  if [[ "$variant" == nopermission ]]; then app="$no_permission"; perm=''; fi
  cat > "$D/$variant.xml" <<XML
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="$app">
  <uses-sdk android:minSdkVersion="24" android:targetSdkVersion="36"/>
  $perm
  <application android:label="SSK TEST ONLY" android:theme="@android:style/Theme.Material.Light.NoActionBar">
    <activity android:name="dev.pschkllr.keypadfixture.FixtureActivity" android:launchMode="singleTop" android:exported="true"/>
    <activity android:name="dev.pschkllr.keypadfixture.FixtureActivity\$OtherWindowActivity" android:exported="false"/>
  </application>
</manifest>
XML
  "$BT/aapt2" link -I "$ANDROID" --manifest "$D/$variant.xml" -o "$D/$variant-unsigned.apk"
  (cd "$D/dex" && zip -q "$D/$variant-unsigned.apk" classes*.dex)
  "$BT/zipalign" -f 4 "$D/$variant-unsigned.apk" "$D/$variant-aligned.apk"
  "$BT/apksigner" sign --ks "$D/test.keystore" --ks-pass pass:android --out "$D/$variant.apk" "$D/$variant-aligned.apk"
  "$BT/apksigner" verify "$D/$variant.apk"
  "$BT/aapt" dump permissions "$D/$variant.apk"
done
device install "$D/normal.apk"
normal_installed=true
if [[ "${SSK_SHARED_WINDOW_ONLY:-0}" != 1 ]]; then
  device install "$D/nopermission.apk"
  no_permission_installed=true
fi
RUN="SSK-$(date +%s)"
app="$normal"
activity=dev.pschkllr.keypadfixture.FixtureActivity
ensure_top() {
  device shell dumpsys activity activities | grep 'topResumedActivity' | grep -F "$app/" |
    grep -F 'FixtureActivity' | grep -v 'OtherWindowActivity' >/dev/null
}
stage() {
  device shell am start -W -n "$app/$activity" --es run "$RUN" --es stage "$1" >/dev/null
  # The shared lifecycle stage briefly opens a second real Activity. Wait
  # for its assertions to finish and for the primary fixture to resume.
  if [[ "$1" == sharedLifecycle ]]; then
    for i in $(seq 1 20); do
      if device logcat -d -s SSKFixture:I | grep -F "$RUN STAGE $1 FAIL" >/dev/null; then
        device logcat -d -s SSKFixture:I | grep -F "$RUN"
        return 1
      fi
      if device logcat -d -s SSKFixture:I | grep -F "$RUN STAGE $1 COMPLETE" >/dev/null && ensure_top; then
        break
      fi
      sleep 0.5
    done
  else
    sleep 0.6
  fi
  ensure_top
  device logcat -d -s SSKFixture:I | grep -F "$RUN STAGE $1 COMPLETE" | tail -1
}
pixel_check() {
  ensure_top
  device exec-out screencap > "$D/screen.raw"
  python3 - "$D/screen.raw" "$1" "$2" <<'PY'
import struct, sys
p, name, expectation = sys.argv[1:]
data = open(p, "rb").read()
if len(data) < 16:
    raise SystemExit("Invalid screenshot output")
w, h, fmt = struct.unpack_from("<III", data)
offset = len(data) - w * h * 4
if offset not in (12, 16):
    raise SystemExit(f"Unexpected raw screenshot format: {w}x{h}, format {fmt}")
samples = []
for y in range(h // 3, 2 * h // 3, 16):
    for x in range(w // 3, 2 * w // 3, 16):
        i = offset + 4 * (y * w + x)
        samples.append(tuple(data[i:i + 3]))
green = sum(abs(r - 19) < 25 and abs(g - 199) < 25 and abs(b - 95) < 25 for r, g, b in samples) / len(samples)
black = sum(max(v) < 25 for v in samples) / len(samples)
ok = green > 0.95 if expectation == "visible" else green < 0.01 and black > 0.95
print(f"{name}: green={green:.3f}; black={black:.3f}; {expectation}; {'PASS' if ok else 'FAIL'}")
if not ok:
    sys.exit(1)
PY
  rm -f "$D/screen.raw"
}
if [[ "${SSK_SHARED_WINDOW_ONLY:-0}" == 1 ]]; then
  stage sharedFirst
  stage sharedLast
  stage sharedLifecycle
  device logcat -d -s SSKFixture:I | grep -F "$RUN" > "$D/results.log"
  if grep -F FAIL "$D/results.log"; then exit 1; fi
  cat "$D/results.log"
  test "$(grep -c ' A13_.* PASS$' "$D/results.log")" -eq 23
  echo "23 shared-window native assertions passed (no screenshot claims)."
  exit 0
fi
stage baseline
pixel_check A11_baseline visible
stage double
pixel_check A11_double protected
stage first
pixel_check A11_first_disable protected
stage last
pixel_check A11_last_disable visible
stage host
pixel_check A08_host_after_releases protected
stage clearHost
pixel_check A08_reset visible
stage sharedFirst
pixel_check A13_first_owner_release protected
stage sharedLast
pixel_check A13_last_owner_release visible
stage sharedLifecycle
stage recreate
sleep 2
ensure_top
device logcat -d -s SSKFixture:I | grep "$RUN A09_" | tail -12
pixel_check A09_after_recreate protected
stage reattachRelease
pixel_check A09_after_release visible
app="$no_permission"
ensure_projection() {
  device shell dumpsys media_projection | grep -F 'RECORD_CONTENT_TASK' | grep -F "$app/" >/dev/null || {
    echo "No verified fixture-only projection; refusing active-capture test" >&2; exit 1;
  }
}
if [[ "${SSK_WAIT_FOR_CAPTURE:-0}" == 1 ]]; then
  stage openWithoutPermission
  echo "Start a legitimate OS MediaProjection single-app share of the disposable no-permission fixture only. Do not share the full screen."
  read -r -p "Press Enter when the fixture-only share is active. "
  ensure_projection
  ensure_top
fi
stage withoutPermission
if [[ "${SSK_WAIT_FOR_CAPTURE:-0}" == 1 ]]; then ensure_projection; fi
pixel_check A10_without_permission protected
stage withoutPermissionRelease
pixel_check A10_release visible
if [[ "${SSK_WAIT_FOR_CAPTURE:-0}" == 1 ]]; then ensure_projection; fi
device logcat -d -s SSKFixture:I | grep -F "$RUN" > "$D/results.log"
if grep -F FAIL "$D/results.log"; then exit 1; fi
cat "$D/results.log"
count="$(grep -c ' PASS$' "$D/results.log")"
test "$count" -eq 58
echo "58 native assertions and 12 sampled screenshot checks passed."
