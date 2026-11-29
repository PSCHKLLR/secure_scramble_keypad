package dev.pschkllr.secure_scramble_keypad

import io.flutter.embedding.engine.plugins.FlutterPlugin

/** SecureScrambleKeypadPlugin */
class SecureScrambleKeypadPlugin :
    FlutterPlugin,
    SecureScrambleKeypadPluginApi {
    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        SecureScrambleKeypadPluginApi.setUp(flutterPluginBinding.binaryMessenger, this)
    }

    override fun getPlatformVersion(): String = "Android ${android.os.Build.VERSION.RELEASE}"

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        SecureScrambleKeypadPluginApi.setUp(binding.binaryMessenger, null)
    }
}
