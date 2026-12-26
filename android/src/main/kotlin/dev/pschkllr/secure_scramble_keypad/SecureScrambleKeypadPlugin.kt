package dev.pschkllr.secure_scramble_keypad

import android.util.Log
import android.app.Activity
import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import android.view.WindowManager
import android.view.Window
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import java.util.function.Consumer

/**
 * Android implementation of `secure_scramble_keypad`.
 *
 * Manages reference-counted `FLAG_SECURE` window protection (preserving any
 * pre-existing flag set by the host app) and Android 15+ screen-recording
 * callbacks.
 */
class SecureScrambleKeypadPlugin :
    FlutterPlugin,
    MethodCallHandler,
    ActivityAware,
    EventChannel.StreamHandler {

    companion object {
        private const val METHOD_CHANNEL_NAME = "secure_scramble_keypad/methods"
        private const val EVENT_CHANNEL_NAME = "secure_scramble_keypad/events"
        private const val TAG = "SecureScrambleKeypad"
    }

    private var methodChannel: MethodChannel? = null
    private var eventChannel: EventChannel? = null
    private var eventSink: EventChannel.EventSink? = null
    private var activity: Activity? = null

    private var activeProtectionCount = 0
    private var wasSecureBeforePlugin = false
    private var isScreenRecorded = false
    private var screenRecordingCallback: Consumer<Int>? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        Log.d(TAG, "Attached to Flutter Engine")
        methodChannel = MethodChannel(binding.binaryMessenger, METHOD_CHANNEL_NAME).also {
            it.setMethodCallHandler(this)
        }
        Log.d(TAG, "MethodChannel registered")
        eventChannel = EventChannel(binding.binaryMessenger, EVENT_CHANNEL_NAME).also {
            it.setStreamHandler(this)
        }
        Log.d(TAG, "EventChannel registered")
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        Log.d(TAG, "Detached from Flutter Engine")
        eventSink = null
        detachActivity(releaseProtection = true)
        activeProtectionCount = 0
        isScreenRecorded = false
        methodChannel?.setMethodCallHandler(null)
        methodChannel = null
        eventChannel?.setStreamHandler(null)
        eventChannel = null
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        Log.d(TAG, "Received method: ${call.method}")
        when (call.method) {
            "enableScreenProtection" -> handleEnableScreenProtection(result)
            "disableScreenProtection" -> handleDisableScreenProtection(result)
            "getScreenProtectionStatus" -> result.success(
                screenProtectionStatus(requireMonitoring = call.arguments == true),
            )
            "isScreenCaptured" -> result.success(isScreenCaptured())
            else -> result.notImplemented()
        }
    }

    private fun handleEnableScreenProtection(result: Result) {
        activeProtectionCount += 1

        if (activeProtectionCount == 1) {
            activity?.window?.let { window ->
                applyWindowProtection(window)
            }
        }

        result.success(null)
    }

    private fun handleDisableScreenProtection(result: Result) {
        if (activeProtectionCount == 0) {
            result.success(null)
            return
        }
        activeProtectionCount -= 1
        if (activeProtectionCount == 0) {
            val window = activity?.window
            if (window != null) {
                releaseWindowProtection(window)
            } else {
                wasSecureBeforePlugin = false
            }
        }

        result.success(null)
    }

    private fun screenProtectionStatus(requireMonitoring: Boolean): String {
        if (activeProtectionCount == 0) return "inactive"
        val host = activity ?: return "pending"
        val window = host.window ?: return "pending"
        if (!isWindowSecure(window)) return "unavailable"
        if (requireMonitoring && eventSink == null) return "unavailable"

        // Older Android or a denied recording callback still permits FLAG_SECURE.
        val temporary = eventSink == null && screenRecordingCallback == null
        return try {
            if (temporary) registerScreenRecordingCallback(host)
            when {
                screenRecordingCallback == null -> "windowOnly"
                isScreenRecorded -> "captured"
                else -> "operational"
            }
        } finally {
            if (temporary) unregisterScreenRecordingCallback(host)
        }
    }

    private fun isScreenCaptured(): Boolean {
        val currentActivity = activity ?: return false
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.VANILLA_ICE_CREAM) return false
        if (screenRecordingCallback != null) return isScreenRecorded

        return try {
            registerScreenRecordingCallback(currentActivity)
            isScreenRecorded
        } finally {
            unregisterScreenRecordingCallback(currentActivity)
        }
    }

    // --- EventChannel.StreamHandler ---

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        val currentActivity = activity
        if (events == null) return

        if (currentActivity != null) {
            registerScreenRecordingCallback(currentActivity)
        } else {
            isScreenRecorded = false
        }
        events.success(currentActivity != null && isScreenRecorded)
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
        activity?.let{ unregisterScreenRecordingCallback(it) }
    }

    // --- ActivityAware ---

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        attachActivity(binding.activity)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        detachActivity(releaseProtection = false)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        attachActivity(binding.activity)
    }

    override fun onDetachedFromActivity() {
       detachActivity(releaseProtection = true)
    }

    private fun isWindowSecure(window: Window): Boolean {
        val flags = window.attributes.flags

        return (flags and WindowManager.LayoutParams.FLAG_SECURE) != 0
    }

    private fun applyWindowProtection(window: Window) {
        wasSecureBeforePlugin = isWindowSecure(window)

        if (!wasSecureBeforePlugin) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    private fun releaseWindowProtection(window: Window) {
        if (!wasSecureBeforePlugin) {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
        wasSecureBeforePlugin = false
    }

    private fun attachActivity(newActivity: Activity) {
        activity = newActivity

        if (activeProtectionCount > 0) {
            applyWindowProtection(newActivity.window)
        }

        val sink = eventSink ?: return

        val previousIsScreenRecorded = isScreenRecorded
        registerScreenRecordingCallback(newActivity)

        if (isScreenRecorded != previousIsScreenRecorded) {
            sink.success(isScreenRecorded)
        }
    }

    private fun detachActivity(releaseProtection: Boolean) {
        val currentActivity = activity
        activity = null
        if (currentActivity != null) {
            unregisterScreenRecordingCallback(currentActivity)
            if (releaseProtection && activeProtectionCount > 0) {
                releaseWindowProtection(currentActivity.window)
            }
        }
        wasSecureBeforePlugin = false
    }

    private fun registerScreenRecordingCallback(targetActivity: Activity) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.VANILLA_ICE_CREAM) {
            isScreenRecorded = false
            return
        }
        // Check before calling WindowManager: a denied registration can leave the
        // framework's process-local recording notifier initialized. A later add
        // may then appear to succeed without a service-side registration.
        if (targetActivity.checkSelfPermission(Manifest.permission.DETECT_SCREEN_RECORDING)
            != PackageManager.PERMISSION_GRANTED
        ) {
            unregisterScreenRecordingCallback(targetActivity)
            isScreenRecorded = false
            return
        }
        if (screenRecordingCallback != null) return

        val callback = object : Consumer<Int> {
            override fun accept(state: Int) {
                if (activity !== targetActivity || screenRecordingCallback !== this) return

                val captured = state == WindowManager.SCREEN_RECORDING_STATE_VISIBLE
                if (captured != isScreenRecorded) {
                    isScreenRecorded = captured
                    eventSink?.success(captured)
                }
            }
        }

        try {
            screenRecordingCallback = callback
            val initialState = targetActivity.windowManager.addScreenRecordingCallback(
                targetActivity.mainExecutor,
                callback,
            )
            isScreenRecorded = initialState == WindowManager.SCREEN_RECORDING_STATE_VISIBLE
        } catch (_: SecurityException) {
            // Host app stripped DETECT_SCREEN_RECORDING; FLAG_SECURE still protects pixels.
            isScreenRecorded = false
            screenRecordingCallback = null
        }
    }

    private fun unregisterScreenRecordingCallback(targetActivity: Activity) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.VANILLA_ICE_CREAM) return
        val callback = screenRecordingCallback ?: return
        try {
            screenRecordingCallback = null
            targetActivity.windowManager.removeScreenRecordingCallback(callback)
        } catch (_: IllegalArgumentException) {
            // Already removed.
        } catch (_: SecurityException) {
            // Permission may be unavailable during cleanup. The local callback
            // reference is already cleared, so stale events cannot be forwarded.
        }
    }
}