package dev.pschkllr.keypadfixture;

import android.app.Activity;
import android.os.Bundle;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.view.WindowManager;
import android.widget.FrameLayout;
import android.widget.TextView;
import android.util.Log;
import java.lang.reflect.Field;
import java.lang.reflect.Proxy;
import dev.pschkllr.secure_scramble_keypad.SecureScrambleKeypadPlugin;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.EventChannel;

public final class FixtureActivity extends Activity {
  private static final String TAG = "SSKFixture";
  private static SecureScrambleKeypadPlugin plugin;
  private static SecureScrambleKeypadPlugin sharedPeer;
  private static FixtureActivity pendingSharedActivity;
  private static boolean awaitingRecreate, detachedForConfig;
  private static int oldIdentity;
  private static Object oldCallback;
  private static int events;
  private static Boolean lastEvent;
  private static String run = "unset";
  private TextView label;

  private void report(String name, boolean passed) {
    Log.i(TAG, run + " " + name + " " + (passed ? "PASS" : "FAIL"));
    if (!passed) throw new AssertionError(name);
  }
  private ActivityPluginBinding activityBinding() {
    return (ActivityPluginBinding) Proxy.newProxyInstance(
      ActivityPluginBinding.class.getClassLoader(),
      new Class<?>[]{ActivityPluginBinding.class},
      (object, method, args) -> {
        if ("getActivity".equals(method.getName())) return this;
        return null;
      });
  }
  private Object readField(String name) throws Exception {
    Field field = SecureScrambleKeypadPlugin.class.getDeclaredField(name);
    field.setAccessible(true);
    return field.get(plugin);
  }
  private boolean secure() {
    return (getWindow().getAttributes().flags & WindowManager.LayoutParams.FLAG_SECURE) != 0;
  }
  private Object call(String method) {
    return call(method, null);
  }
  private Object call(String method, Object arguments) {
    Object[] value = {null};
    boolean[] done = {false};
    plugin.onMethodCall(new MethodCall(method, arguments), new MethodChannel.Result() {
      @Override public void success(Object result) { done[0] = true; value[0] = result; }
      @Override public void error(String code, String message, Object details) { throw new AssertionError(code); }
      @Override public void notImplemented() { throw new AssertionError("not implemented " + method); }
    });
    if (!done[0]) throw new AssertionError("No synchronous response: " + method);
    return value[0];
  }
  private void listen() {
    plugin.onListen(null, new EventChannel.EventSink() {
      @Override public void success(Object event) { events++; lastEvent = (Boolean) event; }
      @Override public void error(String code, String message, Object details) { throw new AssertionError(code); }
      @Override public void endOfStream() { }
    });
  }
  @Override public void onCreate(Bundle state) {
    super.onCreate(state);
    FrameLayout frame = new FrameLayout(this);
    frame.setBackgroundColor(Color.rgb(19,199,95));
    label = new TextView(this);
    label.setTextColor(Color.BLACK); label.setTextSize(24);
    label.setText("Disposable keypad physical fixture (no PINs)");
    frame.addView(label); setContentView(frame);
    if (awaitingRecreate) {
      try {
        plugin.onReattachedToActivityForConfigChanges(activityBinding());
        report("A09_REAL_ACTIVITY_RECREATION", detachedForConfig && oldIdentity != System.identityHashCode(this));
        report("A09_PROTECTED_AFTER_REATTACH", secure());
        report("A09_NEW_ACTIVITY_BOUND", readField("activity") == this);
        report("A09_CALLBACK_REPLACED", oldCallback != null && readField("screenRecordingCallback") != null
            && readField("screenRecordingCallback") != oldCallback);
        report("A09_IDLE_STREAM_STATE", Boolean.FALSE.equals(lastEvent));
        report("A09_STATUS_REATTACHED", "operational".equals(call("getScreenProtectionStatus")));
        awaitingRecreate = false;
        label.setText("REATTACHED / PROTECTED");
      } catch (Throwable ex) { Log.e(TAG,run + " REATTACH FAIL",ex); }
      return;
    }
    plugin = new SecureScrambleKeypadPlugin();
    plugin.onAttachedToActivity(activityBinding());
    stage(getIntent());
  }
  @Override protected void onNewIntent(Intent intent) {
    super.onNewIntent(intent); setIntent(intent); stage(intent);
  }
  @Override protected void onDestroy() {
    if (awaitingRecreate) {
      detachedForConfig = isChangingConfigurations();
      plugin.onDetachedFromActivityForConfigChanges();
      report("A09_STATUS_DETACHED", "pending".equals(call("getScreenProtectionStatus")));
      Log.i(TAG,run + " DETACH changing=" + detachedForConfig);
    } else if (plugin != null) {
      if (sharedPeer != null) {
        sharedPeer.onDetachedFromActivity();
        sharedPeer = null;
      }
      if (pendingSharedActivity == this) pendingSharedActivity = null;
      plugin.onCancel(null);
      plugin.onDetachedFromActivity();
    }
    super.onDestroy();
  }
  private void stage(Intent intent) {
    String id = intent.getStringExtra("run"); if (id != null) run = id;
    String action = intent.getStringExtra("stage"); if (action == null) action = "baseline";
    label.setText("TEST ONLY / " + action);
    try {
      switch (action) {
        case "baseline": report("A11_BASELINE", !secure()); break;
        case "double":
          call("enableScreenProtection"); call("enableScreenProtection");
          report("A11_DOUBLE_ENABLE", secure()); break;
        case "first":
          call("disableScreenProtection"); report("A11_FIRST_DISABLE_RETAINS", secure()); break;
        case "last":
          call("disableScreenProtection"); report("A11_LAST_DISABLE_CLEARS", !secure()); break;
        case "host":
          getWindow().addFlags(WindowManager.LayoutParams.FLAG_SECURE);
          report("A08_HOST_PREEXISTING", secure());
          call("enableScreenProtection"); call("enableScreenProtection");
          call("disableScreenProtection"); report("A11_HOST_FIRST_DISABLE_RETAINS", secure());
          call("disableScreenProtection"); report("A08_HOST_FINAL_DISABLE_RETAINS", secure());
          break;
        case "clearHost":
          getWindow().clearFlags(WindowManager.LayoutParams.FLAG_SECURE);
          report("HOST_FIXTURE_RESET", !secure()); break;
        case "sharedFirst":
          sharedPeer = SharedWindowChecks.firstRelease(this, this::report);
          break;
        case "sharedLast":
          SharedWindowChecks.finalRelease(this, sharedPeer, this::report);
          sharedPeer = null;
          break;
        case "sharedLifecycle":
          pendingSharedActivity = this;
          startActivity(new Intent(this, OtherWindowActivity.class));
          return; // The secondary Activity reports completion before returning.
        case "recreate":
          call("enableScreenProtection"); events = 0; lastEvent = null; listen();
          oldCallback = readField("screenRecordingCallback");
          report("A09_BEFORE_RECREATE", secure() && oldCallback != null && Boolean.FALSE.equals(lastEvent));
          oldIdentity = System.identityHashCode(this); detachedForConfig = false;
          awaitingRecreate = true;
          recreate(); break;
        case "reattachRelease":
          plugin.onCancel(null);
          report("A09_CANCEL_REMOVES_CALLBACK", readField("screenRecordingCallback") == null);
          call("disableScreenProtection"); report("A09_RELEASE_CLEARS", !secure()); break;
        case "openWithoutPermission": break; // unprotected test-only target for optional user-consented projection
        case "withoutPermission":
          report("A10_PERMISSION_ABSENT", checkSelfPermission("android.permission.DETECT_SCREEN_RECORDING")
              != PackageManager.PERMISSION_GRANTED);
          report("A10_QUERY_FALSE", Boolean.FALSE.equals(call("isScreenCaptured")));
          events = 0; lastEvent = null; listen();
          report("A10_IDLE_STREAM_FALSE", events == 1 && Boolean.FALSE.equals(lastEvent));
          report("A10_CALLBACK_NOT_REGISTERED", readField("screenRecordingCallback") == null);
          call("enableScreenProtection"); report("A10_FLAG_PROTECTS_WITHOUT_PERMISSION", secure());
          report("A10_STATUS_WINDOW_ONLY", "windowOnly".equals(call("getScreenProtectionStatus")));
          boolean repeatedFalse = true;
          for (int i = 0; i < 3; i++) {
            repeatedFalse &= Boolean.FALSE.equals(call("isScreenCaptured"));
          }
          report("A10_REPEATED_QUERY_FALSE", repeatedFalse);
          report("A10_MONITORED_STATUS_WINDOW_ONLY", "windowOnly".equals(call("getScreenProtectionStatus", true)));
          report("A10_REPEATED_CALLBACK_ABSENT", readField("screenRecordingCallback") == null);
          plugin.onCancel(null);
          report("A10_CANCEL_CALLBACK_ABSENT", readField("screenRecordingCallback") == null);
          events = 0; lastEvent = null; listen();
          report("A10_RESUBSCRIBE_FALSE", events == 1 && Boolean.FALSE.equals(lastEvent));
          report("A10_RESUBSCRIBE_QUERY_FALSE", Boolean.FALSE.equals(call("isScreenCaptured")));
          plugin.onDetachedFromActivity();
          report("A10_STATUS_DETACHED", "pending".equals(call("getScreenProtectionStatus")));
          plugin.onAttachedToActivity(activityBinding());
          report("A10_REATTACHED_WINDOW_ONLY", secure() && "windowOnly".equals(call("getScreenProtectionStatus", true)));
          report("A10_REATTACHED_QUERY_FALSE", Boolean.FALSE.equals(call("isScreenCaptured")));
          plugin.onCancel(null);
          report("A10_FINAL_CANCEL_CALLBACK_ABSENT", readField("screenRecordingCallback") == null);
          break;
        case "withoutPermissionRelease":
          call("disableScreenProtection"); report("A10_RELEASE_CLEARS", !secure()); break;
        default: throw new AssertionError("Unknown stage: " + action);
      }
      Log.i(TAG,run + " STAGE " + action + " COMPLETE");
    } catch (Throwable ex) { Log.e(TAG,run + " STAGE " + action + " FAIL",ex); }
  }

  public static final class OtherWindowActivity extends Activity {
    @Override public void onCreate(Bundle state) {
      super.onCreate(state);
      FixtureActivity parent = pendingSharedActivity;
      pendingSharedActivity = null;
      try {
        if (parent == null) throw new AssertionError("Missing primary fixture Activity");
        SharedWindowChecks.lifecycle(parent, this, parent::report);
        Log.i(TAG, run + " STAGE sharedLifecycle COMPLETE");
      } catch (Throwable ex) {
        Log.e(TAG, run + " STAGE sharedLifecycle FAIL", ex);
      } finally {
        finish();
      }
    }
  }
}
