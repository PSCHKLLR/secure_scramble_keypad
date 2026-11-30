package dev.pschkllr.secure_scramble_keypad

import android.util.Log
import android.app.Activity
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
        methodChannel?.setMethodCallHandler(null)
        methodChannel = null
        eventChannel?.setStreamHandler(null)
        eventChannel = null
        eventSink = null
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        Log.d(TAG, "Received method: ${call.method}")
        when (call.method) {
            "enableScreenProtection" -> handleEnableScreenProtection(result)
            "disableScreenProtection" -> handleDisableScreenProtection(result)
            "isScreenCaptured" -> result.success(isScreenRecorded)
            else -> result.notImplemented()
        }
    }

    private fun handleEnableScreenProtection(result: Result) {
        val currentActivity = activity
        val wasZero = activeProtectionCount == 0
        activeProtectionCount += 1

        if (currentActivity == null) {
            result.success(null)
            return
        }

        currentActivity.runOnUiThread {
            val window = currentActivity.window
            if (wasZero) {
                wasSecureBeforePlugin = isWindowSecure(window)
            }
            if (!wasSecureBeforePlugin) {
                window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
            }
            result.success(null)
        }
    }

    private fun handleDisableScreenProtection(result: Result) {
        if (activeProtectionCount == 0) {
            result.success(null)
            return
        }

        activeProtectionCount -= 1
        val shouldClear = activeProtectionCount == 0 && !wasSecureBeforePlugin
        val currentActivity = activity

        if (activeProtectionCount == 0) {
            wasSecureBeforePlugin = false
        }

        if (!shouldClear || currentActivity == null) {
            result.success(null)
            return
        }

        currentActivity.runOnUiThread {
            currentActivity.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
            result.success(null)
        }
    }

    // --- EventChannel.StreamHandler ---

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        events?.success(isScreenRecorded)
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    // --- ActivityAware ---

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        attachActivity(binding.activity)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        val currentActivity = activity
        if (currentActivity != null) {
            unregisterScreenRecordingCallback(currentActivity)
        }
        activity = null
        wasSecureBeforePlugin = false
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        attachActivity(binding.activity)
    }

    override fun onDetachedFromActivity() {
        val currentActivity = activity
        if (currentActivity != null) {
            unregisterScreenRecordingCallback(currentActivity)
            if (activeProtectionCount > 0 && !wasSecureBeforePlugin) {
                currentActivity.runOnUiThread {
                    currentActivity.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                }
            }
        }
        activeProtectionCount = 0
        wasSecureBeforePlugin = false
        isScreenRecorded = false
        activity = null
    }

    private fun isWindowSecure(window: Window): Boolean {
        val flags = window.attributes.flags

        return (flags and WindowManager.LayoutParams.FLAG_SECURE) != 0
    }

    private fun attachActivity(newActivity: Activity) {
        

        if (activeProtectionCount > 0) {
            newActivity.runOnUiThread {
                val window = newActivity.window
                wasSecureBeforePlugin = isWindowSecure(window)
                if (!wasSecureBeforePlugin) {
                    window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                }
            }
        }
        activity = newActivity
        registerScreenRecordingCallback(newActivity)
    }

    private fun registerScreenRecordingCallback(targetActivity: Activity) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.VANILLA_ICE_CREAM) {
            isScreenRecorded = false
            return
        }
        if (screenRecordingCallback != null) return

        val callback = Consumer<Int> { state ->
            val captured = state == WindowManager.SCREEN_RECORDING_STATE_VISIBLE
            if (captured != isScreenRecorded) {
                isScreenRecorded = captured
                eventSink?.success(captured)
            }
        }

        try {
            val initialState = targetActivity.windowManager.addScreenRecordingCallback(
                targetActivity.mainExecutor,
                callback,
            )
            screenRecordingCallback = callback
            val initialCaptured = initialState == WindowManager.SCREEN_RECORDING_STATE_VISIBLE
            if (initialCaptured != isScreenRecorded) {
                isScreenRecorded = initialCaptured
                eventSink?.success(initialCaptured)
            }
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
            targetActivity.windowManager.removeScreenRecordingCallback(callback)
        } catch (_: IllegalArgumentException) {
            // Already removed.
        } finally {
            screenRecordingCallback = null
        }
    }
}