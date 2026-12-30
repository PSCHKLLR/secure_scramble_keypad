package dev.pschkllr.keypadfixture;

import android.app.Activity;
import android.view.WindowManager;
import java.lang.reflect.Proxy;
import dev.pschkllr.secure_scramble_keypad.SecureScrambleKeypadPlugin;
import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/** Two plugin instances, real Activity windows; Flutter lifecycle callbacks are driven manually. */
final class SharedWindowChecks {
  interface Reporter { void report(String name, boolean passed); }

  static ActivityPluginBinding binding(Activity activity) {
    return (ActivityPluginBinding) Proxy.newProxyInstance(
        ActivityPluginBinding.class.getClassLoader(),
        new Class<?>[]{ActivityPluginBinding.class},
        (object, method, args) -> "getActivity".equals(method.getName()) ? activity : null);
  }

  private static SecureScrambleKeypadPlugin attach(Activity activity) {
    SecureScrambleKeypadPlugin plugin = new SecureScrambleKeypadPlugin();
    plugin.onAttachedToActivity(binding(activity));
    return plugin;
  }

  private static Object call(SecureScrambleKeypadPlugin plugin, String name) {
    Object[] value = {null};
    boolean[] done = {false};
    plugin.onMethodCall(new MethodCall(name, null), new MethodChannel.Result() {
      @Override public void success(Object result) { done[0] = true; value[0] = result; }
      @Override public void error(String code, String message, Object details) {
        throw new AssertionError(code);
      }
      @Override public void notImplemented() { throw new AssertionError(name); }
    });
    if (!done[0]) throw new AssertionError("No response: " + name);
    return value[0];
  }

  private static boolean secure(Activity host) {
    return (host.getWindow().getAttributes().flags & WindowManager.LayoutParams.FLAG_SECURE) != 0;
  }

  static SecureScrambleKeypadPlugin firstRelease(Activity host, Reporter report) {
    SecureScrambleKeypadPlugin first = attach(host);
    SecureScrambleKeypadPlugin second = attach(host);
    boolean keepSecond = false;
    try {
      report.report("A13_START_UNPROTECTED", !secure(host));
      call(first, "enableScreenProtection");
      call(first, "enableScreenProtection");
      call(second, "enableScreenProtection");
      call(first, "disableScreenProtection");
      report.report("A13_NESTED_RELEASE_RETAINS", secure(host));
      call(first, "disableScreenProtection");
      report.report("A13_FIRST_OWNER_RELEASE_RETAINS", secure(host));
      Object status = call(second, "getScreenProtectionStatus");
      report.report("A13_SECOND_OWNER_STATUS_ACTIVE",
          "operational".equals(status) || "captured".equals(status) || "windowOnly".equals(status));
      keepSecond = true;
      return second;
    } finally {
      first.onDetachedFromActivity();
      if (!keepSecond) second.onDetachedFromActivity();
    }
  }

  static void finalRelease(Activity host, SecureScrambleKeypadPlugin second, Reporter report) {
    try {
      call(second, "disableScreenProtection");
      report.report("A13_LAST_OWNER_RELEASE_CLEARS", !secure(host));
      call(second, "disableScreenProtection");
      report.report("A13_UNBALANCED_DISABLE_IS_NOOP", !secure(host));
    } finally {
      second.onDetachedFromActivity();
    }
  }

  static void lifecycle(Activity host, Activity other, Reporter report) {
    // Reverse release order, no pre-existing host protection.
    SecureScrambleKeypadPlugin first = attach(host);
    SecureScrambleKeypadPlugin second = attach(host);
    try {
      call(first, "enableScreenProtection");
      call(second, "enableScreenProtection");
      call(second, "disableScreenProtection");
      report.report("A13_SECOND_OWNER_RELEASE_RETAINS", secure(host));
      call(first, "disableScreenProtection");
      report.report("A13_REVERSE_LAST_RELEASE_CLEARS", !secure(host));

      // A truly pre-existing host flag survives all releases.
      host.getWindow().addFlags(WindowManager.LayoutParams.FLAG_SECURE);
      call(first, "enableScreenProtection");
      call(second, "enableScreenProtection");
      call(first, "disableScreenProtection");
      report.report("A13_HOST_INTERMEDIATE_RETAINS", secure(host));
      call(second, "disableScreenProtection");
      report.report("A13_HOST_FINAL_RETAINS", secure(host));
      host.getWindow().clearFlags(WindowManager.LayoutParams.FLAG_SECURE);

      // Ordinary Activity detach relinquishes this window, but not nested requests.
      call(first, "enableScreenProtection");
      call(first, "enableScreenProtection");
      call(second, "enableScreenProtection");
      first.onDetachedFromActivity();
      report.report("A13_ORDINARY_DETACH_RETAINS_PEER", secure(host));
      report.report("A13_DETACHED_OWNER_PENDING",
          "pending".equals(call(first, "getScreenProtectionStatus")));
      first.onAttachedToActivity(binding(other));
      report.report("A13_INDEPENDENT_WINDOWS_PROTECTED", secure(host) && secure(other));
      call(second, "disableScreenProtection");
      report.report("A13_OLD_WINDOW_RELEASE_INDEPENDENT", !secure(host) && secure(other));
      call(first, "disableScreenProtection");
      report.report("A13_REATTACHED_NESTED_RETAINS", secure(other));
      call(first, "disableScreenProtection");
      report.report("A13_NEW_WINDOW_FINAL_CLEARS", !secure(other));
      first.onDetachedFromActivity();
      first.onAttachedToActivity(binding(host));

      // Config-change detachment removes the departing owner's bookkeeping;
      // a surviving owner's last ordinary release still restores the old window.
      call(first, "enableScreenProtection");
      call(second, "enableScreenProtection");
      first.onDetachedFromActivityForConfigChanges();
      report.report("A13_CONFIG_DETACH_RETAINS_PEER", secure(host));
      call(second, "disableScreenProtection");
      report.report("A13_CONFIG_OLD_WINDOW_LAST_CLEARS", !secure(host));
      first.onReattachedToActivityForConfigChanges(binding(other));
      report.report("A13_CONFIG_NEW_WINDOW_PROTECTED", secure(other));
      call(first, "disableScreenProtection");
      report.report("A13_CONFIG_NEW_WINDOW_RELEASE_CLEARS", !secure(other));
      first.onDetachedFromActivity();
      first.onAttachedToActivity(binding(host));

      // The plugin does not read this callback's binding. This fixture invokes
      // the engine-detach method directly, not FlutterEngine dispatch.
      call(first, "enableScreenProtection");
      call(second, "enableScreenProtection");
      first.onDetachedFromEngine(new FlutterPlugin.FlutterPluginBinding(
          host.getApplicationContext(), null, null, null, null, null, null));
      report.report("A13_ENGINE_DETACH_RETAINS_PEER", secure(host));
      report.report("A13_ENGINE_DETACH_OWNER_INACTIVE",
          "inactive".equals(call(first, "getScreenProtectionStatus")));
      call(second, "disableScreenProtection");
      report.report("A13_ENGINE_REMAINING_RELEASE_CLEARS", !secure(host));
    } finally {
      first.onDetachedFromActivity();
      second.onDetachedFromActivity();
    }
  }
}
