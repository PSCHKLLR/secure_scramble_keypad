import 'package:flutter/foundation.dart';

import 'secure_scramble_keypad_platform_interface.dart';
import 'src/messages.g.dart';

/// An implementation of [SecureScrambleKeypadPlatform] that uses Pigeon, for
/// non-web platforms.
class PigeonSecureScrambleKeypad extends SecureScrambleKeypadPlatform {
  /// Creates a new plugin implementation instance.
  PigeonSecureScrambleKeypad({@visibleForTesting SecureScrambleKeypadPluginApi? api})
    : _hostApi = api ?? SecureScrambleKeypadPluginApi();

  final SecureScrambleKeypadPluginApi _hostApi;

  @override
  Future<String?> getPlatformVersion() async {
    return _hostApi.getPlatformVersion();
  }
}
